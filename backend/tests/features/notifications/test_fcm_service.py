from datetime import datetime, timezone
from types import SimpleNamespace
import uuid

import pytest
from firebase_admin import messaging
from sqlalchemy import select

from app.features.chat.models import Chat
from app.features.me.models import User
from app.features.notifications.models import Device, Notification
from app.features.notifications.services import fcm
from app.features.reminders.models import Reminder

UID = "user-1"
OTHER_UID = "user-2"
CHAT_ID = uuid.UUID("11111111-1111-4111-8111-111111111111")
REMINDER_ID = uuid.UUID("22222222-2222-4222-8222-222222222222")


def _seed_chat(db):
    db.add(User(id=UID, email="u1@example.com"))
    db.flush()
    db.add(Chat(id=CHAT_ID, user_id=UID, title="Made-up rental contract"))
    db.commit()


def _seed_devices(db, tokens, *, user_id=UID):
    if db.get(User, user_id) is None:
        db.add(User(id=user_id, email=f"{user_id}@example.com"))
    db.add_all(
        [Device(token=token, user_id=user_id, platform="android") for token in tokens]
    )
    db.commit()


@pytest.fixture
def batch(monkeypatch):
    """Records firebase_admin.messaging multicast calls without touching Firebase."""
    calls = []
    app_calls = []

    sentinel = SimpleNamespace(name="aqdy")

    def firebase_app():
        app_calls.append(True)
        return sentinel

    responses = []

    def send_each(message, *, dry_run=False, app=None):
        calls.append(
            {
                "message": message,
                "dry_run": dry_run,
                "app": app,
            }
        )
        return responses.pop(0) if responses else SimpleNamespace(
            failure_count=0,
            responses=[SimpleNamespace(exception=None) for _ in message.tokens],
        )

    monkeypatch.setattr(fcm, "firebase_app", firebase_app)
    monkeypatch.setattr(fcm.messaging, "send_each_for_multicast", send_each)
    return SimpleNamespace(
        calls=calls,
        app_calls=app_calls,
        sentinel=sentinel,
        responses=responses,
    )


def test_add_notification_persists_and_returns_uuid(db):
    _seed_chat(db)

    notification_id = fcm.add_notification(UID, "analysis_done", str(CHAT_ID))

    parsed = uuid.UUID(notification_id)
    db.expire_all()
    row = db.get(Notification, parsed)
    assert row is not None
    assert row.id == parsed
    assert row.user_id == UID
    assert row.type == "analysis_done"
    assert row.chat_id == CHAT_ID
    assert row.reminder_id is None
    assert row.read is False
    assert row.created_at is not None


def test_add_notification_stores_reminder_due(db):
    _seed_chat(db)
    db.add(
        Reminder(
            id=REMINDER_ID,
            user_id=UID,
            chat_id=CHAT_ID,
            name="Ask about the deposit",
            remind_at=datetime(2026, 12, 20, 9, 0, tzinfo=timezone.utc),
        )
    )
    db.commit()

    notification_id = fcm.add_notification(
        UID, "reminder_due", str(CHAT_ID), str(REMINDER_ID)
    )

    db.expire_all()
    row = db.get(Notification, uuid.UUID(notification_id))
    assert row is not None
    assert row.type == "reminder_due"
    assert row.reminder_id == REMINDER_ID


def test_send_to_user_pushes_to_every_device_of_that_user(db, batch):
    _seed_devices(db, ["token-b", "token-a"])
    _seed_devices(db, ["other-user-token"], user_id=OTHER_UID)
    data = {
        "type": "analysis_done",
        "chat_id": str(CHAT_ID),
        "notification_id": "notification-1",
    }
    notification = {
        "title": "Analysis ready",
        "body": 'Your review of "Made-up rental contract" is ready.',
    }

    fcm.send_to_user(UID, data, notification)

    assert batch.app_calls == [True]
    assert len(batch.calls) == 1
    call = batch.calls[0]
    assert call["app"] is batch.sentinel
    assert call["dry_run"] is False
    message = call["message"]
    assert sorted(message.tokens) == ["token-a", "token-b"]
    assert message.data == data
    assert message.notification.title == notification["title"]
    assert message.notification.body == notification["body"]


def test_send_to_user_without_devices_does_nothing(db, batch):
    _seed_devices(db, ["other-user-token"], user_id=OTHER_UID)

    fcm.send_to_user(UID, {"type": "analysis_done", "chat_id": str(CHAT_ID)})

    assert batch.calls == []
    assert batch.app_calls == []


def test_send_to_user_supports_data_only_pushes(db, batch):
    _seed_devices(db, ["token-only"])

    fcm.send_to_user(
        UID,
        {"type": "analysis_failed", "chat_id": str(CHAT_ID), "notification_id": "n-2"},
        None,
    )

    message = batch.calls[0]["message"]
    assert message.tokens == ["token-only"]
    assert message.data == {
        "type": "analysis_failed",
        "chat_id": str(CHAT_ID),
        "notification_id": "n-2",
    }
    assert message.notification is None


def test_send_to_user_chunks_more_than_500_tokens(db, batch):
    tokens = [f"token-{i:03d}" for i in range(501)]
    _seed_devices(db, tokens)

    fcm.send_to_user(UID, {"type": "reminder_due", "chat_id": str(CHAT_ID)})

    assert [len(call["message"].tokens) for call in batch.calls] == [500, 1]
    sent = [token for call in batch.calls for token in call["message"].tokens]
    assert sorted(sent) == sorted(tokens)


def test_send_to_user_does_not_log_tokens_or_content(db, batch, caplog):
    _seed_devices(db, ["secret-token"])
    batch.responses.append(
        SimpleNamespace(
            failure_count=1,
            responses=[SimpleNamespace(exception=RuntimeError("temporary"))],
        )
    )

    with caplog.at_level("WARNING"):
        fcm.send_to_user(
            UID,
            {"type": "analysis_done", "chat_id": str(CHAT_ID)},
            {"title": "Title", "body": "Body text"},
        )

    assert "1" in caplog.text
    assert "secret-token" not in caplog.text
    assert "Body text" not in caplog.text


def test_send_to_user_deletes_only_unregistered_tokens(db, batch, caplog):
    _seed_devices(db, ["token-ok", "token-stale", "token-temporary"])
    _seed_devices(db, ["other-user-token"], user_id=OTHER_UID)
    batch.responses.append(
        SimpleNamespace(
            failure_count=2,
            responses=[
                SimpleNamespace(exception=None),
                SimpleNamespace(exception=messaging.UnregisteredError("not registered")),
                SimpleNamespace(exception=RuntimeError("temporary")),
            ],
        )
    )

    with caplog.at_level("INFO"):
        fcm.send_to_user(
            UID,
            {"type": "analysis_done", "chat_id": str(CHAT_ID)},
            {"title": "Title", "body": "Body text"},
        )

    db.expire_all()
    tokens = sorted(
        db.scalars(select(Device.token).where(Device.user_id == UID)).all()
    )
    assert tokens == ["token-ok", "token-temporary"]
    assert db.get(Device, "other-user-token") is not None
    assert "1" in caplog.text
    assert "token-stale" not in caplog.text
    assert "token-temporary" not in caplog.text
    assert "other-user-token" not in caplog.text
