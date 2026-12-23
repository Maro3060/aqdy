"""app.features.me.services.limits: periods, plan limits, usage, check_and_count (real test database)."""

import threading
import time
import uuid
from dataclasses import replace
from datetime import datetime, timezone

import pytest
from sqlalchemy import text

from app import create_app
from app.core import db as core_db
from app.core.errors import ApiError
from app.features.me.services import limits


@pytest.fixture
def ctx(app, db):
    with app.app_context():
        yield db


def _add_user(db, uid="u1", plan="standard"):
    db.execute(text("insert into users (id, plan) values (:u, :p)"), {"u": uid, "p": plan})


def _usage(db, uid="u1", period=None):
    row = db.execute(
        text("select scans, exports from usage where user_id = :u and period = :p"),
        {"u": uid, "p": period or limits.current_period()},
    ).first()
    return tuple(row) if row else None


def _assert_limit_error(exc_info):
    assert exc_info.value.status == 403
    assert exc_info.value.code == "plan_limit_reached"


# --- current_period, limits_for ----------------------------------------------------------------------


def test_current_period_is_the_utc_month():
    assert limits.current_period(datetime(2026, 12, 31, 23, 30, tzinfo=timezone.utc)) == "2026-12"
    assert limits.current_period(datetime(2027, 1, 1, 0, 0, tzinfo=timezone.utc)) == "2027-01"


def test_current_period_now_has_the_right_shape():
    p = limits.current_period()
    assert len(p) == 7 and p[4] == "-"


def test_limits_for_reads_settings(app):
    with app.app_context():
        assert limits.limits_for("standard") == {"scan": 10, "export": 5}
        assert limits.limits_for("pro") == {"scan": None, "export": None}
        assert limits.limits_for("unknown") == {"scan": 10, "export": 5}


# --- usage_for ---------------------------------------------------------------------------------------


def test_usage_for_new_user_is_zero_and_creates_no_row(ctx):
    _add_user(ctx)
    assert limits.usage_for("u1", "standard") == {
        "period": limits.current_period(),
        "scans": 0,
        "scans_limit": 10,
        "exports": 0,
        "exports_limit": 5,
    }
    assert _usage(ctx) is None


def test_usage_for_pro_has_null_limits(ctx):
    _add_user(ctx, plan="pro")
    usage = limits.usage_for("u1", "pro")
    assert usage["scans_limit"] is None and usage["exports_limit"] is None


# --- check_and_count ---------------------------------------------------------------------------------


def test_counts_one_use_per_call(ctx):
    _add_user(ctx)
    limits.check_and_count("u1", "scan")
    limits.check_and_count("u1", "scan")
    limits.check_and_count("u1", "export")
    assert _usage(ctx) == (2, 1)
    assert limits.usage_for("u1", "standard")["scans"] == 2


def test_raises_when_the_limit_is_used_up(ctx):
    _add_user(ctx)
    for _ in range(5):
        limits.check_and_count("u1", "export")
    with pytest.raises(ApiError) as exc_info:
        limits.check_and_count("u1", "export")
    _assert_limit_error(exc_info)
    assert _usage(ctx) == (0, 5)


def test_pro_is_unlimited(ctx):
    _add_user(ctx, plan="pro")
    for _ in range(25):
        limits.check_and_count("u1", "scan")
    assert _usage(ctx) == (25, 0)


def test_a_new_month_starts_at_zero(ctx, monkeypatch):
    _add_user(ctx)
    monkeypatch.setattr(limits, "current_period", lambda now=None: "2026-11")
    for _ in range(5):
        limits.check_and_count("u1", "export")
    monkeypatch.setattr(limits, "current_period", lambda now=None: "2026-12")
    limits.check_and_count("u1", "export")
    assert _usage(ctx, period="2026-11") == (0, 5)
    assert _usage(ctx, period="2026-12") == (0, 1)


def test_limit_zero_blocks_the_first_use(app, db):
    app.config["SETTINGS"] = replace(app.config["SETTINGS"], plan_standard_scans=0)
    with app.app_context():
        _add_user(db)
        with pytest.raises(ApiError) as exc_info:
            limits.check_and_count("u1", "scan")
    _assert_limit_error(exc_info)
    assert _usage(db) is None


def test_creates_a_missing_user(ctx):
    limits.check_and_count("ghost", "scan")
    row = ctx.execute(text("select email, plan from users where id = 'ghost'")).first()
    assert tuple(row) == (None, "standard")
    assert _usage(ctx, uid="ghost") == (1, 0)


def test_does_not_commit_so_a_caller_rollback_undoes_the_count(ctx):
    _add_user(ctx)
    ctx.commit()  # the user row is kept (a savepoint inside the test's transaction)
    limits.check_and_count("u1", "scan")
    ctx.rollback()
    assert _usage(ctx) is None


def test_rejects_an_unknown_kind(ctx):
    with pytest.raises(ValueError):
        limits.check_and_count("u1", "upload")


def test_two_concurrent_calls_with_one_use_left_only_one_passes(settings, db_engine):
    """Real commits on two connections; cleans up its own user."""
    app = create_app(settings)
    core_db.session.remove()
    core_db.session.configure(bind=db_engine)
    uid = f"race-{uuid.uuid4()}"
    results: dict[str, str] = {}

    def call(name: str, hold: float):
        with app.app_context():
            try:
                limits.check_and_count(uid, "export")
                time.sleep(hold)  # keep the row locked, as a caller doing its own work would
                core_db.session.commit()
                results[name] = "ok"
            except ApiError as e:
                core_db.session.rollback()
                results[name] = e.code
            finally:
                core_db.session.remove()

    try:
        with app.app_context():
            core_db.session.execute(text("insert into users (id) values (:u)"), {"u": uid})
            core_db.session.execute(
                text("insert into usage (user_id, period, exports) values (:u, :p, 4)"),
                {"u": uid, "p": limits.current_period()},
            )
            core_db.session.commit()
            core_db.session.remove()
        first = threading.Thread(target=call, args=("first", 0.5))
        second = threading.Thread(target=call, args=("second", 0))
        first.start()
        time.sleep(0.15)
        second.start()
        first.join(10)
        second.join(10)
        assert sorted(results.values()) == ["ok", "plan_limit_reached"]
        with app.app_context():
            exports = core_db.session.execute(
                text("select exports from usage where user_id = :u"), {"u": uid}
            ).scalar()
            assert exports == 5
    finally:
        with app.app_context():
            core_db.session.execute(text("delete from users where id = :u"), {"u": uid})
            core_db.session.commit()
            core_db.session.remove()
        core_db.session.configure(bind=None)


# --- refund_use --------------------------------------------------------------------------------------


def test_refund_gives_back_one_use_of_that_kind_only(ctx):
    _add_user(ctx)
    for kind in ("scan", "scan", "export"):
        limits.check_and_count("u1", kind)
    limits.refund_use("u1", "scan", limits.current_period())
    assert _usage(ctx) == (1, 1)
    limits.refund_use("u1", "export", limits.current_period())
    assert _usage(ctx) == (1, 0)


def test_refund_never_goes_below_zero(ctx):
    _add_user(ctx)
    limits.check_and_count("u1", "scan")
    limits.refund_use("u1", "scan", limits.current_period())
    limits.refund_use("u1", "scan", limits.current_period())
    assert _usage(ctx) == (0, 0)


def test_refund_without_a_usage_row_does_nothing(ctx):
    _add_user(ctx)
    limits.refund_use("u1", "scan", limits.current_period())
    assert _usage(ctx) is None


def test_refund_changes_only_the_given_user_and_month(ctx):
    _add_user(ctx)
    _add_user(ctx, uid="u2")
    ctx.execute(
        text(
            "insert into usage (user_id, period, scans) values"
            " ('u1', '2026-11', 3), ('u1', '2026-12', 3), ('u2', '2026-11', 3)"
        )
    )
    limits.refund_use("u1", "scan", "2026-11")
    assert _usage(ctx, period="2026-11") == (2, 0)
    assert _usage(ctx, period="2026-12") == (3, 0)
    assert _usage(ctx, uid="u2", period="2026-11") == (3, 0)


def test_refund_at_the_limit_allows_one_more_use(ctx):
    _add_user(ctx)
    for _ in range(5):
        limits.check_and_count("u1", "export")
    limits.refund_use("u1", "export", limits.current_period())
    limits.check_and_count("u1", "export")
    with pytest.raises(ApiError) as exc_info:
        limits.check_and_count("u1", "export")
    _assert_limit_error(exc_info)


def test_refund_does_not_commit_so_a_caller_rollback_undoes_it(ctx):
    _add_user(ctx)
    limits.check_and_count("u1", "scan")
    ctx.commit()  # kept (a savepoint inside the test's transaction)
    limits.refund_use("u1", "scan", limits.current_period())
    ctx.rollback()
    assert _usage(ctx) == (1, 0)


def test_refund_rejects_an_unknown_kind(ctx):
    with pytest.raises(ValueError):
        limits.refund_use("u1", "upload", limits.current_period())
