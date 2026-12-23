"""POST /internal/reminders/dispatch against docs/api-contract.md ("Reminders" -> Sending)."""

from datetime import datetime, timedelta, timezone
import logging
import uuid

import pytest
from sqlalchemy import func, select, text

from app.features.chat.models import Chat
from app.features.me.models import User
from app.features.notifications.models import Notification
from app.features.reminders.models import Reminder

UID = "user-1"  # FakeFirebase: "good-token" -> uid user-1, email u1@example.com
OTHER_UID = "user-2"
SECRET = "dispatch-test-secret"
ENV_NAME = "REMINDERS_DISPATCH_SECRET"


def _future(hours: int = 24) -> datetime:
    return datetime.now(timezone.utc).replace(microsecond=0) + timedelta(hours=hours)


def _past(minutes: int = 10) -> datetime:
    return datetime.now(timezone.utc).replace(microsecond=0) - timedelta(minutes=minutes)


@pytest.fixture
def secret(monkeypatch):
    monkeypatch.setenv(ENV_NAME, SECRET)
    return SECRET


class FakeFcm:
    """Stands in for the notifications feature's FCM functions (N1 signatures in architecture.md)."""

    def __init__(self):
        self.added: list[dict] = []
        self.pushes: list[dict] = []
        self.fail_add_for: set[str] = set()
        self.fail_push_for: set[str] = set()
        self._next_id = 0

    def add_notification(self, user_id: str, type: str, chat_id: str, reminder_id: str | None = None) -> str:
        if user_id in self.fail_add_for:
            raise RuntimeError("notification store down")
        self._next_id += 1
        notification_id = f"00000000-0000-4000-8000-{self._next_id:012d}"
        self.added.append(
            {
                "user_id": user_id,
                "type": type,
                "chat_id": chat_id,
                "reminder_id": reminder_id,
                "notification_id": notification_id,
            }
        )
        return notification_id

    def send_to_user(self, user_id: str, data: dict[str, str], notification: dict | None = None) -> None:
        if user_id in self.fail_push_for:
            raise RuntimeError("fcm down")
        self.pushes.append(
            {"user_id": user_id, "data": data, "notification": notification}
        )


@pytest.fixture
def fcm(monkeypatch):
    fake = FakeFcm()
    monkeypatch.setattr("app.features.reminders.services.dispatch.add_notification", fake.add_notification)
    monkeypatch.setattr("app.features.reminders.services.dispatch.send_to_user", fake.send_to_user)
    return fake


def _dispatch(client, secret: str | None = SECRET, **headers):
    if secret is not None:
        headers["X-Dispatch-Secret"] = secret
    return client.post("/internal/reminders/dispatch", headers=headers)


def _seed_user(db, uid: str = UID, locale: str | None = "en") -> None:
    db.add(User(id=uid, email=f"{uid}@example.com", locale=locale))
    db.commit()


def _seed_chat(db, user_id: str = UID, title: str | None = "Lease Agreement") -> uuid.UUID:
    chat_id = uuid.uuid4()
    db.add(Chat(id=chat_id, user_id=user_id, title=title))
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
    db.add(
        Reminder(
            id=reminder_id,
            user_id=user_id,
            chat_id=chat_id,
            name=name,
            remind_at=remind_at or _past(10),
            sent=sent,
        )
    )
    db.commit()
    return reminder_id


def _stored_sent(db, reminder_id: uuid.UUID) -> bool:
    """Read the row through a fresh session so a prior request's teardown cannot leave stale state."""
    db.remove()
    return db.execute(select(Reminder.sent).where(Reminder.id == reminder_id)).scalar_one()


# --- secret header -----------------------------------------------------------------------------------


def test_missing_secret_header_is_401(client, secret, fcm):
    resp = _dispatch(client, secret=None)

    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"
    assert fcm.added == []
    assert fcm.pushes == []


def test_wrong_secret_header_is_401(client, secret, fcm):
    resp = _dispatch(client, secret="not-the-secret")

    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"
    assert fcm.added == []
    assert fcm.pushes == []


def test_unconfigured_secret_rejects_every_request(client, monkeypatch, fcm):
    monkeypatch.delenv(ENV_NAME, raising=False)

    resp = _dispatch(client, secret="anything")
    empty_resp = _dispatch(client, secret="")

    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"
    assert empty_resp.status_code == 401
    assert fcm.added == []
    assert fcm.pushes == []


def test_secret_header_alone_is_enough_without_bearer_token(client, secret, fcm, db):
    # No Authorization header: this is not an app endpoint.
    resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 0}


# --- due reminders -----------------------------------------------------------------------------------


def test_no_due_reminders_dispatches_zero(client, secret, fcm, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    _seed_reminder(db, UID, chat_id, name="Future", remind_at=_future(2), sent=False)
    _seed_reminder(db, UID, chat_id, name="Already sent", remind_at=_past(60), sent=True)

    resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 0}
    assert fcm.added == []
    assert fcm.pushes == []


def test_due_reminder_adds_notification_sends_push_and_marks_sent(client, secret, fcm, db):
    _seed_user(db, locale="en")
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id, name="Renew lease", remind_at=_past(5), sent=False)

    resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 1}
    assert len(fcm.added) == 1
    added = fcm.added[0]
    assert added["user_id"] == UID
    assert added["type"] == "reminder_due"
    assert added["chat_id"] == str(chat_id)
    assert added["reminder_id"] == str(reminder_id)
    notification_id = added["notification_id"]

    assert fcm.pushes == [
        {
            "user_id": UID,
            "data": {
                "type": "reminder_due",
                "chat_id": str(chat_id),
                "reminder_id": str(reminder_id),
                "notification_id": notification_id,
            },
            "notification": {
                "title": "Reminder",
                "body": 'Your reminder "Renew lease" is due.',
            },
        }
    ]
    assert _stored_sent(db, reminder_id) is True


def test_due_reminder_is_marked_sent_in_db(client, secret, fcm, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id, name="Notice period", remind_at=_past(1), sent=False)

    resp = _dispatch(client)

    assert resp.status_code == 200
    db.remove()
    stored = db.execute(select(Reminder).where(Reminder.id == reminder_id)).scalar_one()
    assert stored.sent is True
    assert stored.name == "Notice period"


def test_future_and_already_sent_reminders_are_left_untouched(client, secret, fcm, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    due_id = _seed_reminder(db, UID, chat_id, name="Due", remind_at=_past(2), sent=False)
    future_id = _seed_reminder(db, UID, chat_id, name="Future", remind_at=_future(1), sent=False)
    sent_id = _seed_reminder(db, UID, chat_id, name="Sent", remind_at=_past(3), sent=True)

    resp = _dispatch(client)

    assert resp.get_json() == {"dispatched": 1}
    assert _stored_sent(db, due_id) is True
    assert _stored_sent(db, future_id) is False
    assert _stored_sent(db, sent_id) is True
    assert [n["reminder_id"] for n in fcm.added] == [str(due_id)]


def test_second_dispatch_is_idempotent(client, secret, fcm, db):
    _seed_user(db)
    chat_id = _seed_chat(db)
    _seed_reminder(db, UID, chat_id, name="Once", remind_at=_past(1), sent=False)

    first = _dispatch(client)
    second = _dispatch(client)

    assert first.get_json() == {"dispatched": 1}
    assert second.get_json() == {"dispatched": 0}
    assert len(fcm.added) == 1
    assert len(fcm.pushes) == 1


def test_multiple_users_due_reminders_all_dispatched_in_remind_at_order(client, secret, fcm, db):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    chat_one = _seed_chat(db, UID, title="First")
    chat_two = _seed_chat(db, OTHER_UID, title="Second")
    newer_id = _seed_reminder(db, UID, chat_one, name="Newer due", remind_at=_past(1), sent=False)
    older_id = _seed_reminder(db, OTHER_UID, chat_two, name="Older due", remind_at=_past(30), sent=False)

    resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 2}
    assert [n["reminder_id"] for n in fcm.added] == [str(older_id), str(newer_id)]
    assert [p["user_id"] for p in fcm.pushes] == [OTHER_UID, UID]
    assert _stored_sent(db, older_id) is True
    assert _stored_sent(db, newer_id) is True


def test_push_copy_uses_arabic_when_user_locale_is_ar(client, secret, fcm, db):
    _seed_user(db, UID, locale="ar")
    chat_id = _seed_chat(db)
    reminder_id = _seed_reminder(db, UID, chat_id, name="تجديد العقد", remind_at=_past(3), sent=False)

    resp = _dispatch(client)

    assert resp.get_json() == {"dispatched": 1}
    assert fcm.pushes[0]["data"]["reminder_id"] == str(reminder_id)
    assert fcm.pushes[0]["notification"] == {
        "title": "تذكير",
        "body": 'حان موعد تذكيرك "تجديد العقد".',
    }


def test_push_copy_defaults_to_english_when_locale_is_null(client, secret, fcm, db):
    _seed_user(db, UID, locale=None)
    chat_id = _seed_chat(db)
    _seed_reminder(db, UID, chat_id, name="Renew lease", remind_at=_past(3), sent=False)

    _dispatch(client)

    assert fcm.pushes[0]["notification"] == {
        "title": "Reminder",
        "body": 'Your reminder "Renew lease" is due.',
    }


# --- failure handling --------------------------------------------------------------------------------


def test_push_failure_keeps_reminder_sent_and_continues_with_other_users(client, secret, fcm, db, caplog):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    chat_one = _seed_chat(db, UID)
    chat_two = _seed_chat(db, OTHER_UID)
    failing_id = _seed_reminder(db, UID, chat_one, name="Private lease name", remind_at=_past(5), sent=False)
    working_id = _seed_reminder(db, OTHER_UID, chat_two, name="Other lease", remind_at=_past(4), sent=False)
    fcm.fail_push_for.add(UID)

    with caplog.at_level(logging.ERROR):
        resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 2}
    assert _stored_sent(db, failing_id) is True
    assert _stored_sent(db, working_id) is True
    assert [p["user_id"] for p in fcm.pushes] == [OTHER_UID]
    assert any(str(failing_id) in r.getMessage() for r in caplog.records)
    assert "RuntimeError" in caplog.text
    assert "Private lease name" not in caplog.text


def test_notification_failure_skips_push_and_continues(client, secret, fcm, db, caplog):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    chat_one = _seed_chat(db, UID)
    chat_two = _seed_chat(db, OTHER_UID)
    failing_id = _seed_reminder(db, UID, chat_one, name="Secret reminder", remind_at=_past(5), sent=False)
    working_id = _seed_reminder(db, OTHER_UID, chat_two, name="Working", remind_at=_past(4), sent=False)
    fcm.fail_add_for.add(UID)

    with caplog.at_level(logging.ERROR):
        resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 2}
    assert _stored_sent(db, failing_id) is True
    assert _stored_sent(db, working_id) is True
    assert [p["user_id"] for p in fcm.pushes] == [OTHER_UID]
    assert "Secret reminder" not in caplog.text


def test_db_error_in_notification_rolls_back_session_and_continues(
    client, secret, fcm, db, monkeypatch, caplog
):
    _seed_user(db, UID)
    _seed_user(db, OTHER_UID)
    chat_one = _seed_chat(db, UID)
    chat_two = _seed_chat(db, OTHER_UID)
    failing_id = _seed_reminder(
        db, UID, chat_one, name="Database failure lease", remind_at=_past(5), sent=False
    )
    working_id = _seed_reminder(
        db, OTHER_UID, chat_two, name="Working lease", remind_at=_past(4), sent=False
    )
    add_notification = fcm.add_notification

    def fail_with_database_error(user_id, *args, **kwargs):
        if user_id == UID:
            db.execute(text("SELECT 1 / 0"))
        return add_notification(user_id, *args, **kwargs)

    monkeypatch.setattr(
        "app.features.reminders.services.dispatch.add_notification",
        fail_with_database_error,
    )

    with caplog.at_level(logging.ERROR):
        resp = _dispatch(client)

    assert resp.status_code == 200
    assert resp.get_json() == {"dispatched": 2}
    assert _stored_sent(db, failing_id) is True
    assert _stored_sent(db, working_id) is True
    assert [p["user_id"] for p in fcm.pushes] == [OTHER_UID]
    assert str(failing_id) in caplog.text
    assert "DataError" in caplog.text
    assert "division by zero" not in caplog.text
    assert "Database failure lease" not in caplog.text


# --- surrounding routes ------------------------------------------------------------------------------


def test_v1_reminders_routes_keep_their_paths_after_prefix_change(client, fake_firebase):
    resp = client.post("/v1/reminders", json={})

    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"


def test_unrelated_routes_are_not_captured(client):
    resp = client.post("/internal/reminders/dispatch/extra")

    assert resp.status_code == 404


def test_dispatch_creates_no_notification_rows_by_itself(client, secret, fcm, db):
    # The feed row is owned by notifications (N1); reminders only calls add_notification.
    _seed_user(db)
    chat_id = _seed_chat(db)
    _seed_reminder(db, UID, chat_id, name="Renew", remind_at=_past(1), sent=False)

    _dispatch(client)

    db.remove()
    assert db.execute(select(func.count()).select_from(Notification)).scalar() == 0
