"""/v1/reminders CRUD routes against docs/api-contract.md ("Reminders")."""

import base64
from datetime import datetime, timedelta, timezone
import json
import logging
import uuid
from urllib.parse import urlencode

import pytest
from sqlalchemy import func, select

from app.features.chat.models import Chat
from app.features.me.models import User
from app.features.reminders.models import Reminder

UID = "user-1"  # FakeFirebase: "good-token" -> uid user-1, email u1@example.com
OTHER_UID = "user-2"


def _utc(dt: datetime) -> str:
    return dt.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def _future(hours: int = 24) -> datetime:
    return datetime.now(timezone.utc).replace(microsecond=0) + timedelta(hours=hours)


def _past(hours: int = 24) -> datetime:
    return datetime.now(timezone.utc).replace(microsecond=0) - timedelta(hours=hours)


def _parse_utc(value: str) -> datetime:
    assert value.endswith("Z"), f"Expected UTC timestamp ending in Z, got {value!r}"
    return datetime.fromisoformat(value[:-1] + "+00:00")


def _raw_cursor(payload: object) -> str:
    raw = json.dumps(payload, separators=(",", ":")).encode("utf-8")
    return base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")


@pytest.fixture
def api(client, fake_firebase, auth_header, db):
    """Authenticated client backed by the rolled-back test database."""

    class Api:
        def get(self, path="/v1/reminders", **kwargs):
            return client.get(path, headers=auth_header, **kwargs)

        def post(self, path="/v1/reminders", **kwargs):
            return client.post(path, headers=auth_header, **kwargs)

        def patch(self, path, **kwargs):
            return client.patch(path, headers=auth_header, **kwargs)

        def delete(self, path):
            return client.delete(path, headers=auth_header)

    return Api()


def _seed_user(db, uid: str = UID) -> None:
    user = User(id=uid, email=f"{uid}@example.com")
    db.add(user)
    db.commit()


def _seed_chat(db, user_id: str = UID, title: str | None = "Lease Agreement") -> uuid.UUID:
    chat_id = uuid.uuid4()
    chat = Chat(id=chat_id, user_id=user_id, title=title)
    db.add(chat)
    db.commit()
    return chat_id


def _seed_reminder(
    db,
    user_id: str,
    chat_id: uuid.UUID,
    name: str = "Renew lease",
    remind_at: datetime | None = None,
    sent: bool = False,
) -> uuid.UUID:
    reminder_id = uuid.uuid4()
    reminder = Reminder(
        id=reminder_id,
        user_id=user_id,
        chat_id=chat_id,
        name=name,
        remind_at=remind_at or _future(24),
        sent=sent,
    )
    db.add(reminder)
    db.commit()
    return reminder_id


def _stored_reminder(db, reminder_id: uuid.UUID) -> Reminder | None:
    """Read the row through a fresh session so a prior request's teardown cannot leave stale state."""
    db.remove()
    return db.execute(select(Reminder).where(Reminder.id == reminder_id)).scalar_one_or_none()


def _assert_reminder_shape(body: dict, *, name: str, chat_id: uuid.UUID, chat_title: str | None, sent: bool):
    assert set(body.keys()) == {
        "reminder_id",
        "name",
        "chat_id",
        "chat_title",
        "remind_at",
        "sent",
        "created_at",
    }
    uuid.UUID(body["reminder_id"])
    assert body["name"] == name
    assert body["chat_id"] == str(chat_id)
    assert body["chat_title"] == chat_title
    assert body["sent"] is sent
    _parse_utc(body["remind_at"])
    _parse_utc(body["created_at"])


# --- auth --------------------------------------------------------------------------------------------


@pytest.mark.parametrize(
    "method,path",
    [
        ("get", "/v1/reminders"),
        ("post", "/v1/reminders"),
        ("patch", f"/v1/reminders/{uuid.uuid4()}"),
        ("delete", f"/v1/reminders/{uuid.uuid4()}"),
    ],
)
def test_every_route_needs_a_token(client, fake_firebase, method, path):
    resp = getattr(client, method)(path)
    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"


@pytest.mark.parametrize(
    "method,path",
    [
        ("get", "/v1/reminders"),
        ("post", "/v1/reminders"),
        ("patch", f"/v1/reminders/{uuid.uuid4()}"),
        ("delete", f"/v1/reminders/{uuid.uuid4()}"),
    ],
)
def test_every_route_rejects_bad_token(client, fake_firebase, method, path):
    resp = getattr(client, method)(path, headers={"Authorization": "Bearer bad-token"})
    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"


# --- POST /v1/reminders ------------------------------------------------------------------------------


def test_post_creates_reminder_and_returns_201(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db, title="Rental Contract")
    when = _future(48)

    resp = api.post(json={"name": "Send notice", "chat_id": str(chat_id), "remind_at": _utc(when)})

    assert resp.status_code == 201
    body = resp.get_json()
    _assert_reminder_shape(body, name="Send notice", chat_id=chat_id, chat_title="Rental Contract", sent=False)
    assert _parse_utc(body["remind_at"]) == when

    stored = _stored_reminder(db, uuid.UUID(body["reminder_id"]))
    assert stored is not None
    assert stored.user_id == UID
    assert stored.chat_id == chat_id
    assert stored.name == "Send notice"
    assert stored.sent is False


def test_post_returns_null_chat_title_when_chat_untitled(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db, title=None)

    resp = api.post(json={"name": "Check renewal", "chat_id": str(chat_id), "remind_at": _utc(_future(12))})

    assert resp.status_code == 201
    body = resp.get_json()
    _assert_reminder_shape(body, name="Check renewal", chat_id=chat_id, chat_title=None, sent=False)


def test_post_normalizes_timezone_offset_to_utc(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    target_utc = _future(72)
    plus_two = target_utc.astimezone(timezone(timedelta(hours=2))).isoformat()

    resp = api.post(json={"name": "Payment due", "chat_id": str(chat_id), "remind_at": plus_two})

    assert resp.status_code == 201
    assert _parse_utc(resp.get_json()["remind_at"]) == target_utc


def test_post_accepts_name_boundary_lengths(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)

    r1 = api.post(json={"name": "A", "chat_id": str(chat_id), "remind_at": _utc(_future(1))})
    r100 = api.post(json={"name": "x" * 100, "chat_id": str(chat_id), "remind_at": _utc(_future(2))})
    padded = api.post(
        json={"name": f"  {'y' * 100}  ", "chat_id": str(chat_id), "remind_at": _utc(_future(3))}
    )

    assert r1.status_code == 201
    assert r100.status_code == 201
    assert padded.status_code == 201
    assert padded.get_json()["name"] == "y" * 100


def test_post_returns_404_for_missing_chat(api, db):
    _seed_user(db)

    resp = api.post(json={"name": "Notice", "chat_id": str(uuid.uuid4()), "remind_at": _utc(_future(5))})

    assert resp.status_code == 404
    assert resp.get_json()["error"]["code"] == "not_found"
    assert db.execute(select(func.count()).select_from(Reminder)).scalar() == 0


def test_post_returns_404_for_other_users_chat(api, db):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    other_chat_id = _seed_chat(db, user_id=OTHER_UID, title="Private")

    resp = api.post(json={"name": "Notice", "chat_id": str(other_chat_id), "remind_at": _utc(_future(5))})

    assert resp.status_code == 404
    assert resp.get_json()["error"]["code"] == "not_found"
    assert db.execute(select(func.count()).select_from(Reminder)).scalar() == 0


@pytest.mark.parametrize(
    "make_body",
    [
        lambda cid: {},
        lambda cid: {"chat_id": cid, "remind_at": _utc(_future(5))},
        lambda cid: {"name": "Notice", "remind_at": _utc(_future(5))},
        lambda cid: {"name": "Notice", "chat_id": cid},
        lambda cid: {"name": "", "chat_id": cid, "remind_at": _utc(_future(5))},
        lambda cid: {"name": "   ", "chat_id": cid, "remind_at": _utc(_future(5))},
        lambda cid: {"name": "x" * 101, "chat_id": cid, "remind_at": _utc(_future(5))},
        lambda cid: {"name": 123, "chat_id": cid, "remind_at": _utc(_future(5))},
        lambda cid: {"name": "Notice", "chat_id": "not-a-uuid", "remind_at": _utc(_future(5))},
        lambda cid: {"name": "Notice", "chat_id": 123, "remind_at": _utc(_future(5))},
        lambda cid: {"name": "Notice", "chat_id": cid, "remind_at": "not-a-date"},
        lambda cid: {"name": "Notice", "chat_id": cid, "remind_at": 12345},
        lambda cid: {"name": "Notice", "chat_id": cid, "remind_at": _future(5).replace(tzinfo=None).isoformat()},
        lambda cid: {"name": "Notice", "chat_id": cid, "remind_at": _utc(_past(1))},
        lambda cid: {"name": "Notice", "chat_id": cid, "remind_at": _utc(_future(5)), "extra": True},
        lambda cid: ["not", "an", "object"],
        lambda cid: "plain-string",
    ],
)
def test_post_rejects_invalid_body(api, db, make_body):
    _seed_user(db)
    chat_id = _seed_chat(db)

    resp = api.post(json=make_body(str(chat_id)))

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"
    assert db.execute(select(func.count()).select_from(Reminder)).scalar() == 0


def test_post_rejects_non_json_body(api, db):
    _seed_user(db)

    resp = api.post(data="name=Notice", content_type="application/x-www-form-urlencoded")

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


# --- GET /v1/reminders -------------------------------------------------------------------------------


def test_get_empty_list(api, db):
    _seed_user(db)

    resp = api.get()

    assert resp.status_code == 200
    assert resp.get_json() == {"items": [], "next_cursor": None}


def test_get_defaults_to_upcoming_soonest_first_and_scopes_to_user(api, db):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    chat_id = _seed_chat(db, UID, title="Lease")
    untitled_id = _seed_chat(db, UID, title=None)
    other_chat_id = _seed_chat(db, OTHER_UID, title="Other Lease")

    later_id = _seed_reminder(db, UID, chat_id, name="Later", remind_at=_future(72), sent=False)
    sooner_id = _seed_reminder(db, UID, untitled_id, name="Sooner", remind_at=_future(12), sent=False)
    _seed_reminder(db, UID, chat_id, name="Already sent", remind_at=_past(6), sent=True)
    _seed_reminder(db, OTHER_UID, other_chat_id, name="Other user", remind_at=_future(6), sent=False)

    resp = api.get()

    assert resp.status_code == 200
    body = resp.get_json()
    assert body["next_cursor"] is None
    assert [item["reminder_id"] for item in body["items"]] == [str(sooner_id), str(later_id)]
    _assert_reminder_shape(body["items"][0], name="Sooner", chat_id=untitled_id, chat_title=None, sent=False)
    _assert_reminder_shape(body["items"][1], name="Later", chat_id=chat_id, chat_title="Lease", sent=False)


def test_get_status_past_returns_sent_newest_first(api, db):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    chat_id = _seed_chat(db, UID, title="Work Contract")
    other_chat_id = _seed_chat(db, OTHER_UID, title="Other")

    older_id = _seed_reminder(db, UID, chat_id, name="Older sent", remind_at=_past(72), sent=True)
    newer_id = _seed_reminder(db, UID, chat_id, name="Newer sent", remind_at=_past(2), sent=True)
    _seed_reminder(db, UID, chat_id, name="Upcoming", remind_at=_future(12), sent=False)
    _seed_reminder(db, OTHER_UID, other_chat_id, name="Other sent", remind_at=_past(1), sent=True)

    resp = api.get("/v1/reminders?status=past")

    assert resp.status_code == 200
    body = resp.get_json()
    assert body["next_cursor"] is None
    assert [item["reminder_id"] for item in body["items"]] == [str(newer_id), str(older_id)]
    assert all(item["sent"] is True for item in body["items"])


def test_get_upcoming_cursor_pagination_with_ties(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    same_time = _future(24)

    r1 = _seed_reminder(db, UID, chat_id, name="R1", remind_at=same_time, sent=False)
    r2 = _seed_reminder(db, UID, chat_id, name="R2", remind_at=same_time, sent=False)
    r3 = _seed_reminder(db, UID, chat_id, name="R3", remind_at=same_time, sent=False)
    r4 = _seed_reminder(db, UID, chat_id, name="R4", remind_at=_future(48), sent=False)
    expected_ids = [str(rid) for rid in sorted([r1, r2, r3])] + [str(r4)]

    p1 = api.get("/v1/reminders?status=upcoming&limit=2")
    assert p1.status_code == 200
    b1 = p1.get_json()
    assert len(b1["items"]) == 2
    assert b1["next_cursor"] is not None

    query = urlencode({"status": "upcoming", "limit": 2, "cursor": b1["next_cursor"]})
    p2 = api.get(f"/v1/reminders?{query}")
    assert p2.status_code == 200
    b2 = p2.get_json()
    assert len(b2["items"]) == 2
    assert b2["next_cursor"] is None

    seen_ids = [item["reminder_id"] for item in b1["items"] + b2["items"]]
    assert seen_ids == expected_ids


def test_get_past_cursor_pagination(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)

    r1_id = _seed_reminder(db, UID, chat_id, name="P1", remind_at=_past(1), sent=True)
    r2_id = _seed_reminder(db, UID, chat_id, name="P2", remind_at=_past(2), sent=True)
    r3_id = _seed_reminder(db, UID, chat_id, name="P3", remind_at=_past(3), sent=True)

    p1 = api.get("/v1/reminders?status=past&limit=2")
    assert p1.status_code == 200
    b1 = p1.get_json()
    assert [item["reminder_id"] for item in b1["items"]] == [str(r1_id), str(r2_id)]
    assert b1["next_cursor"] is not None

    query = urlencode({"status": "past", "limit": 2, "cursor": b1["next_cursor"]})
    p2 = api.get(f"/v1/reminders?{query}")
    assert p2.status_code == 200
    b2 = p2.get_json()
    assert [item["reminder_id"] for item in b2["items"]] == [str(r3_id)]
    assert b2["next_cursor"] is None


def test_get_defaults_to_limit_20(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    seeded_ids = [
        str(_seed_reminder(db, UID, chat_id, name=f"R{i}", remind_at=_future(24 + i), sent=False))
        for i in range(25)
    ]
    expected_ids = seeded_ids[:20]

    resp = api.get("/v1/reminders?status=upcoming")

    assert resp.status_code == 200
    body = resp.get_json()
    assert len(body["items"]) == 20
    assert [item["reminder_id"] for item in body["items"]] == expected_ids
    assert body["next_cursor"] is not None


def test_get_accepts_max_limit_50(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    seeded_ids = [
        str(_seed_reminder(db, UID, chat_id, name=f"R{i}", remind_at=_future(24 + i), sent=False))
        for i in range(55)
    ]
    expected_ids = seeded_ids[:50]

    resp = api.get("/v1/reminders?status=upcoming&limit=50")

    assert resp.status_code == 200
    body = resp.get_json()
    assert len(body["items"]) == 50
    assert [item["reminder_id"] for item in body["items"]] == expected_ids
    assert body["next_cursor"] is not None


@pytest.mark.parametrize(
    "query",
    [
        "status=invalid",
        "limit=0",
        "limit=-5",
        "limit=51",
        "limit=abc",
        "cursor=not-a-valid-cursor",
    ],
)
def test_get_rejects_invalid_query_params(api, db, query):
    _seed_user(db)

    resp = api.get(f"/v1/reminders?{query}")

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


@pytest.mark.parametrize(
    "payload",
    [
        {"t": "2027-01-15T09:00:00+00:00", "id": 123},
        {"t": 123, "id": str(uuid.uuid4())},
        {"t": "2027-01-15T09:00:00+00:00"},
        {"t": "2027-01-15T09:00:00+00:00", "id": str(uuid.uuid4()), "extra": True},
        {"t": "2027-01-15T09:00:00", "id": str(uuid.uuid4())},
        {"t": "not-a-date", "id": str(uuid.uuid4())},
        {"t": "2027-01-15T09:00:00+00:00", "id": "not-a-uuid"},
        ["not", "a", "dict"],
    ],
)
def test_get_rejects_malformed_cursor_payloads(api, db, payload):
    _seed_user(db)
    query = urlencode({"cursor": _raw_cursor(payload)})

    resp = api.get(f"/v1/reminders?{query}")

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


# --- PATCH /v1/reminders/{reminder_id} ---------------------------------------------------------------


def test_patch_updates_name_only(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db, title="Vendor NDA")
    when = _future(24)
    reminder_id = _seed_reminder(db, UID, chat_id, name="Old name", remind_at=when, sent=False)

    resp = api.patch(f"/v1/reminders/{reminder_id}", json={"name": "New name"})

    assert resp.status_code == 200
    body = resp.get_json()
    _assert_reminder_shape(body, name="New name", chat_id=chat_id, chat_title="Vendor NDA", sent=False)
    assert _parse_utc(body["remind_at"]) == when


def test_patch_accepts_trimmed_name_at_length_limit(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db, title="Lease")
    reminder_id = _seed_reminder(db, UID, chat_id, name="Old")

    resp = api.patch(f"/v1/reminders/{reminder_id}", json={"name": f"  {'z' * 100}  "})

    assert resp.status_code == 200
    assert resp.get_json()["name"] == "z" * 100


def test_patch_changing_remind_at_on_sent_reminder_makes_it_upcoming(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db, title="Lease")
    reminder_id = _seed_reminder(db, UID, chat_id, name="Renew", remind_at=_past(24), sent=True)
    new_time = _future(48)

    resp = api.patch(f"/v1/reminders/{reminder_id}", json={"remind_at": _utc(new_time)})

    assert resp.status_code == 200
    body = resp.get_json()
    assert body["sent"] is False
    assert _parse_utc(body["remind_at"]) == new_time

    upcoming_ids = [i["reminder_id"] for i in api.get("/v1/reminders?status=upcoming").get_json()["items"]]
    past_ids = [i["reminder_id"] for i in api.get("/v1/reminders?status=past").get_json()["items"]]
    assert str(reminder_id) in upcoming_ids
    assert str(reminder_id) not in past_ids


def test_patch_updating_only_name_on_sent_reminder_keeps_sent_true(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db, title="Lease")
    reminder_id = _seed_reminder(db, UID, chat_id, name="Old", remind_at=_past(24), sent=True)

    resp = api.patch(f"/v1/reminders/{reminder_id}", json={"name": "Renamed"})

    assert resp.status_code == 200
    body = resp.get_json()
    assert body["name"] == "Renamed"
    assert body["sent"] is True


def test_patch_returns_404_for_missing_malformed_or_other_users_reminder(api, db):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    other_chat_id = _seed_chat(db, OTHER_UID)
    other_reminder_id = _seed_reminder(db, OTHER_UID, other_chat_id, name="Keep me")

    for target in (str(uuid.uuid4()), "not-a-uuid", str(other_reminder_id)):
        resp = api.patch(f"/v1/reminders/{target}", json={"name": "Hijack"})
        assert resp.status_code == 404
        assert resp.get_json()["error"]["code"] == "not_found"

    stored = _stored_reminder(db, other_reminder_id)
    assert stored is not None
    assert stored.name == "Keep me"


@pytest.mark.parametrize(
    "body",
    [
        {},
        {"sent": False},
        {"chat_id": str(uuid.uuid4())},
        {"name": ""},
        {"name": "   "},
        {"name": "x" * 101},
        {"name": 42},
        {"remind_at": "invalid"},
        {"remind_at": _future(5).replace(tzinfo=None).isoformat()},
        {"remind_at": _utc(_past(1))},
        ["name"],
    ],
)
def test_patch_rejects_invalid_body(api, db, body):
    _seed_user(db)
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id, name="Original")

    resp = api.patch(f"/v1/reminders/{reminder_id}", json=body)

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"
    stored = _stored_reminder(db, reminder_id)
    assert stored is not None
    assert stored.name == "Original"


def test_patch_rejects_non_json_body(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id, name="Original")

    resp = api.patch(
        f"/v1/reminders/{reminder_id}",
        data="name=New",
        content_type="application/x-www-form-urlencoded",
    )

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


# --- DELETE /v1/reminders/{reminder_id} --------------------------------------------------------------


def test_delete_removes_reminder_and_returns_204(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id)

    resp = api.delete(f"/v1/reminders/{reminder_id}")

    assert resp.status_code == 204
    assert resp.data == b""
    assert _stored_reminder(db, reminder_id) is None


def test_delete_returns_404_for_missing_malformed_or_other_users_reminder(api, db):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    other_chat_id = _seed_chat(db, OTHER_UID)
    other_reminder_id = _seed_reminder(db, OTHER_UID, other_chat_id)

    for target in (str(uuid.uuid4()), "not-a-uuid", str(other_reminder_id)):
        resp = api.delete(f"/v1/reminders/{target}")
        assert resp.status_code == 404
        assert resp.get_json()["error"]["code"] == "not_found"

    assert _stored_reminder(db, other_reminder_id) is not None


def test_deleting_chat_cascades_reminders(api, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id)

    db.delete(db.get(Chat, chat_id))
    db.flush()
    db.expire_all()

    stored = db.execute(select(Reminder).where(Reminder.id == reminder_id)).scalar_one_or_none()
    assert stored is None


# --- logging -----------------------------------------------------------------------------------------


def test_reminders_do_not_log_names_or_chat_titles(api, db, caplog):
    _seed_user(db)
    chat_title = "Confidential lease title"
    chat_id = _seed_chat(db, title=chat_title)
    reminder_name = "Confidential reminder name"

    with caplog.at_level(logging.DEBUG):
        created = api.post(
            json={"name": reminder_name, "chat_id": str(chat_id), "remind_at": _utc(_future(5))}
        )
        assert created.status_code == 201
        reminder_id = created.get_json()["reminder_id"]
        assert api.get().status_code == 200
        patched = api.patch(f"/v1/reminders/{reminder_id}", json={"name": f"{reminder_name} updated"})
        assert patched.status_code == 200
        assert api.delete(f"/v1/reminders/{reminder_id}").status_code == 204

    assert reminder_name not in caplog.text
    assert chat_title not in caplog.text

def test_get_filters_by_remind_at_not_sent_flag(api, db):
    _seed_user(db, UID)
    chat_id = _seed_chat(db, UID, title="Lease")

    past_unsent_id = _seed_reminder(db, UID, chat_id, name="Past unsent", remind_at=_past(6), sent=False)
    future_sent_id = _seed_reminder(db, UID, chat_id, name="Future sent", remind_at=_future(12), sent=True)

    upcoming = api.get("/v1/reminders?status=upcoming")
    past = api.get("/v1/reminders?status=past")

    assert upcoming.status_code == 200
    assert past.status_code == 200
    assert [item["reminder_id"] for item in upcoming.get_json()["items"]] == [str(future_sent_id)]
    assert [item["reminder_id"] for item in past.get_json()["items"]] == [str(past_unsent_id)]
    # `sent` follows the time too: nothing on the server sets it any more.
    assert upcoming.get_json()["items"][0]["sent"] is False
    assert past.get_json()["items"][0]["sent"] is True
