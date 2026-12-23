"""Monthly plan limits and usage. check_and_count is shared with chat (scan) and pdf (export), refund_use with chat."""

from datetime import datetime, timezone
from typing import Literal

from flask import current_app
from sqlalchemy import select, update
from sqlalchemy.dialects.postgresql import insert

from app.core.db import session
from app.core.errors import ApiError
from app.features.me.models import Usage, User

Kind = Literal["scan", "export"]
_COLUMNS = {"scan": "scans", "export": "exports"}


def current_period(now: datetime | None = None) -> str:
    """The UTC calendar month, YYYY-MM."""
    return (now or datetime.now(timezone.utc)).astimezone(timezone.utc).strftime("%Y-%m")


def limits_for(plan: str) -> dict[str, int | None]:
    """Monthly limits of a plan; None = unlimited. An unknown plan gets the standard limits."""
    s = current_app.config["SETTINGS"]
    if plan == "pro":
        return {"scan": s.plan_pro_scans, "export": s.plan_pro_exports}
    return {"scan": s.plan_standard_scans, "export": s.plan_standard_exports}


def usage_for(user_id: str, plan: str) -> dict:
    """The profile's `usage` object for the current period. Creates no row."""
    period = current_period()
    row = session.get(Usage, (user_id, period))
    lim = limits_for(plan)
    return {
        "period": period,
        "scans": row.scans if row else 0,
        "scans_limit": lim["scan"],
        "exports": row.exports if row else 0,
        "exports_limit": lim["export"],
    }


def check_and_count(user_id: str, kind: Kind) -> None:
    """Counts one use of `kind` this month, or raises 403 plan_limit_reached when the limit is used up.

    Runs inside the caller's transaction and does not commit: the use is final when the caller commits,
    so a request that fails before its commit costs nothing. The upsert locks the usage row, so concurrent
    calls wait for each other and cannot both pass the last use.
    """
    if kind not in _COLUMNS:
        raise ValueError(f"unknown kind: {kind!r}")
    session.execute(insert(User).values(id=user_id).on_conflict_do_nothing(index_elements=[User.id]))
    plan = session.execute(select(User.plan).where(User.id == user_id)).scalar_one()
    limit = limits_for(plan)[kind]
    if limit is not None and limit <= 0:
        raise _limit_reached(kind)

    column = getattr(Usage, _COLUMNS[kind])
    stmt = insert(Usage).values(user_id=user_id, period=current_period(), **{_COLUMNS[kind]: 1})
    stmt = stmt.on_conflict_do_update(
        index_elements=[Usage.user_id, Usage.period],
        set_={_COLUMNS[kind]: column + 1},
        where=(column < limit) if limit is not None else None,
    ).returning(column)
    if session.execute(stmt).first() is None:
        raise _limit_reached(kind)


def refund_use(user_id: str, kind: Kind, period: str) -> None:
    """Gives back one use of `kind` counted in `period` (YYYY-MM), never below 0. No usage row: does nothing.

    Runs inside the caller's transaction and does not commit. The caller makes sure each use is refunded once.
    """
    if kind not in _COLUMNS:
        raise ValueError(f"unknown kind: {kind!r}")
    column = getattr(Usage, _COLUMNS[kind])
    session.execute(
        update(Usage)
        .where(Usage.user_id == user_id, Usage.period == period, column > 0)
        .values({column: column - 1})
    )


def _limit_reached(kind: str) -> ApiError:
    return ApiError(403, "plan_limit_reached", f"Monthly {kind} limit of the plan is used up")
