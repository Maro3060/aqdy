import base64
import json
import uuid
from datetime import datetime, timedelta, timezone

import pytest

from app.features.chat.models import Analysis, Chat, Message
from app.features.me.models import User
from app.features.notifications.models import Notification
from app.features.reminders.models import Reminder

UID = "user-1"
OTHER_UID = "user-2"
T0 = datetime(2026, 12, 19, 10, 0, tzinfo=timezone.utc)


def _at(hours: int = 0, minutes: int = 0) -> datetime:
    return T0 + timedelta(hours=hours, minutes=minutes)


@pytest.fixture
def api(client, fake_firebase, auth_header, db):
    class Api:
        def get(self, path="/v1/notifications"):
            return client.get(path, headers=auth_header)

        def read(self, notification_id):
            return client.post(
                f"/v1/notifications/{notification_id}/read", headers=auth_header
            )

        def read_all(self):
            return client.post("/v1/notifications/read-all", headers=auth_header)

    return Api()


def _add_user(db, user_id=UID, email="u1@example.com"):
    db.add(User(id=user_id, email=email))
    db.flush()


def _add_chat(db, user_id=UID, title="Made-up chat"):
    chat = Chat(id=uuid.uuid4(), user_id=user_id, title=title)
    db.add(chat)
    db.flush()
    return chat


def _add_analysis(db, chat, title, created_at=None):
    message = Message(chat_id=chat.id, role="user", kind="analysis")
    db.add(message)
    db.flush()
    analysis = Analysis(
        chat_id=chat.id,
        message_id=message.id,
        schema_version="1",
        prompt_version="1",
        data={"contract_title": title} if title is not None else {},
    )
    if created_at is not None:
        analysis.created_at = created_at
    db.add(analysis)
    db.flush()
    return analysis


def _add_reminder(db, chat, name="Ask about the deposit"):
    reminder = Reminder(
        id=uuid.uuid4(),
        user_id=chat.user_id,
        chat_id=chat.id,
        name=name,
        remind_at=_at(hours=24),
    )
    db.add(reminder)
    db.flush()
    return reminder


def _add_notification(
    db,
    chat,
    *,
    user_id=UID,
    type="analysis_done",
    reminder=None,
    read=False,
    created_at=None,
    notification_id=None,
):
    notification = Notification(
        id=notification_id or uuid.uuid4(),
        user_id=user_id,
        type=type,
        chat_id=chat.id,
        reminder_id=reminder.id if reminder is not None else None,
        read=read,
    )
    if created_at is not None:
        notification.created_at = created_at
    db.add(notification)
    db.flush()
    return notification


def _b64(value) -> str:
    if not isinstance(value, str):
        value = json.dumps(value)
    return base64.urlsafe_b64encode(value.encode("utf-8")).decode("ascii").rstrip("=")


def test_feed_and_read_endpoints_require_auth(client):
    notification_id = uuid.uuid4()
    requests = (
        ("get", "/v1/notifications"),
        ("post", f"/v1/notifications/{notification_id}/read"),
        ("post", "/v1/notifications/read-all"),
    )
    for method, path in requests:
        resp = getattr(client, method)(path)
        assert resp.status_code == 401
        assert resp.get_json()["error"]["code"] == "unauthorized"


def test_empty_feed(api, db):
    resp = api.get()

    assert resp.status_code == 200
    assert resp.get_json() == {
        "items": [],
        "unread_count": 0,
        "next_cursor": None,
    }


def test_feed_returns_only_callers_items_newest_first_with_titles(api, db):
    _add_user(db)
    _add_user(db, OTHER_UID, "u2@example.com")

    done_chat = _add_chat(db, title="New Chat")
    _add_analysis(db, done_chat, "Older title", created_at=_at(minutes=-20))
    _add_analysis(db, done_chat, "Made-up lease", created_at=_at(minutes=-10))
    failed_chat = _add_chat(db)
    _add_analysis(db, failed_chat, "Failed contract title")
    reminder_chat = _add_chat(db)
    reminder = _add_reminder(db, reminder_chat, "Ask about the deposit")
    other_chat = _add_chat(db, user_id=OTHER_UID)

    done = _add_notification(
        db, done_chat, type="analysis_done", created_at=_at(hours=2)
    )
    failed = _add_notification(
        db, failed_chat, type="analysis_failed", created_at=_at(hours=1)
    )
    due = _add_notification(
        db,
        reminder_chat,
        type="reminder_due",
        reminder=reminder,
        read=True,
        created_at=_at(),
    )
    _add_notification(
        db,
        other_chat,
        user_id=OTHER_UID,
        type="analysis_done",
        created_at=_at(hours=3),
    )
    db.commit()
    done_id = str(done.id)
    done_chat_id = str(done_chat.id)
    failed_id = str(failed.id)
    failed_chat_id = str(failed_chat.id)
    due_id = str(due.id)
    reminder_chat_id = str(reminder_chat.id)
    reminder_id = str(reminder.id)

    resp = api.get()

    assert resp.status_code == 200
    assert resp.get_json() == {
        "items": [
            {
                "notification_id": done_id,
                "type": "analysis_done",
                "chat_id": done_chat_id,
                "title": "Made-up lease",
                "read": False,
                "created_at": "2026-12-19T12:00:00Z",
            },
            {
                "notification_id": failed_id,
                "type": "analysis_failed",
                "chat_id": failed_chat_id,
                "title": None,
                "read": False,
                "created_at": "2026-12-19T11:00:00Z",
            },
            {
                "notification_id": due_id,
                "type": "reminder_due",
                "chat_id": reminder_chat_id,
                "title": "Ask about the deposit",
                "read": True,
                "created_at": "2026-12-19T10:00:00Z",
                "reminder_id": reminder_id,
            },
        ],
        "unread_count": 2,
        "next_cursor": None,
    }


def test_analysis_done_without_analysis_has_null_title(api, db):
    _add_user(db)
    chat = _add_chat(db)
    notification = _add_notification(
        db, chat, type="analysis_done", created_at=_at()
    )
    db.commit()
    notification_id = str(notification.id)

    item = api.get().get_json()["items"][0]

    assert item["notification_id"] == notification_id
    assert item["title"] is None


def test_default_page_is_20_and_cursor_returns_the_rest(api, db):
    _add_user(db)
    chat = _add_chat(db)
    notifications = [
        _add_notification(
            db,
            chat,
            created_at=_at(minutes=index),
            notification_id=uuid.UUID(int=index + 1),
        )
        for index in range(21)
    ]
    db.commit()
    notification_ids = [str(notification.id) for notification in notifications]
    chat_id = str(chat.id)

    first = api.get()

    assert first.status_code == 200
    first_body = first.get_json()
    assert len(first_body["items"]) == 20
    assert first_body["unread_count"] == 21
    assert first_body["items"][0]["notification_id"] == notification_ids[20]
    assert first_body["items"][-1]["notification_id"] == notification_ids[1]
    assert first_body["next_cursor"] is not None

    second = api.get(f"/v1/notifications?cursor={first_body['next_cursor']}")

    assert second.status_code == 200
    second_body = second.get_json()
    assert second_body == {
        "items": [
            {
                "notification_id": notification_ids[0],
                "type": "analysis_done",
                "chat_id": chat_id,
                "title": None,
                "read": False,
                "created_at": "2026-12-19T10:00:00Z",
            }
        ],
        "unread_count": 21,
        "next_cursor": None,
    }


def test_same_timestamp_ties_are_ordered_and_paged_by_id(api, db):
    _add_user(db)
    chat = _add_chat(db)
    ids = [uuid.UUID(int=1), uuid.UUID(int=2), uuid.UUID(int=3)]
    for notification_id in ids:
        _add_notification(
            db,
            chat,
            created_at=_at(),
            notification_id=notification_id,
        )
    db.commit()

    first = api.get("/v1/notifications?limit=2").get_json()
    assert [item["notification_id"] for item in first["items"]] == [
        str(ids[2]),
        str(ids[1]),
    ]
    assert first["next_cursor"] is not None

    second = api.get(
        f"/v1/notifications?limit=2&cursor={first['next_cursor']}"
    ).get_json()
    assert [item["notification_id"] for item in second["items"]] == [str(ids[0])]
    assert second["next_cursor"] is None


@pytest.mark.parametrize("value", ["", "0", "-1", "51", "abc", "1.5", " 2"])
def test_limit_rejects_invalid_values(api, db, value):
    resp = api.get(f"/v1/notifications?limit={value}")

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


def test_limit_accepts_50(api, db):
    resp = api.get("/v1/notifications?limit=50")

    assert resp.status_code == 200
    assert resp.get_json()["items"] == []


@pytest.mark.parametrize(
    "cursor",
    [
        "",
        "not-base64!!",
        _b64("not json"),
        _b64([]),
        _b64({"created_at": "2026-12-19T10:00:00Z"}),
        _b64(
            {
                "created_at": "2026-12-19T10:00:00",
                "notification_id": str(uuid.uuid4()),
            }
        ),
        _b64(
            {
                "created_at": "2026-12-19T10:00:00Z",
                "notification_id": "not-a-uuid",
            }
        ),
        _b64(
            {
                "created_at": "2026-12-19T10:00:00Z",
                "notification_id": str(uuid.uuid4()),
                "extra": 1,
            }
        ),
    ],
)
def test_cursor_rejects_malformed_values(api, db, cursor):
    resp = api.get(f"/v1/notifications?cursor={cursor}")

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


def test_mark_read_marks_only_callers_notification(api, db):
    _add_user(db)
    _add_user(db, OTHER_UID, "u2@example.com")
    chat = _add_chat(db)
    other_chat = _add_chat(db, user_id=OTHER_UID)
    notification = _add_notification(db, chat)
    other = _add_notification(db, other_chat, user_id=OTHER_UID)
    db.commit()
    notification_id = notification.id
    other_id = other.id

    resp = api.read(notification_id)

    assert resp.status_code == 204
    assert resp.get_data() == b""
    db.expire_all()
    assert db.get(Notification, notification_id).read is True
    assert db.get(Notification, other_id).read is False
    feed = api.get().get_json()
    assert feed["unread_count"] == 0
    assert feed["items"][0]["read"] is True

    again = api.read(notification_id)
    assert again.status_code == 204
    assert again.get_data() == b""


def test_mark_read_unknown_or_foreign_is_404(api, db):
    _add_user(db, OTHER_UID, "u2@example.com")
    other_chat = _add_chat(db, user_id=OTHER_UID)
    foreign = _add_notification(db, other_chat, user_id=OTHER_UID)
    db.commit()
    foreign_id = foreign.id

    unknown = api.read(uuid.uuid4())
    foreign_resp = api.read(foreign_id)

    assert unknown.status_code == 404
    assert unknown.get_json()["error"]["code"] == "not_found"
    assert foreign_resp.status_code == 404
    assert foreign_resp.get_json()["error"]["code"] == "not_found"
    db.expire_all()
    assert db.get(Notification, foreign_id).read is False


def test_read_all_marks_all_and_only_callers_notifications(api, db):
    _add_user(db)
    _add_user(db, OTHER_UID, "u2@example.com")
    chat = _add_chat(db)
    other_chat = _add_chat(db, user_id=OTHER_UID)
    first = _add_notification(db, chat, created_at=_at())
    second = _add_notification(db, chat, created_at=_at(minutes=1))
    already = _add_notification(db, chat, read=True, created_at=_at(minutes=2))
    other = _add_notification(db, other_chat, user_id=OTHER_UID)
    db.commit()
    first_id = first.id
    second_id = second.id
    already_id = already.id
    other_id = other.id

    resp = api.read_all()

    assert resp.status_code == 204
    assert resp.get_data() == b""
    db.expire_all()
    assert db.get(Notification, first_id).read is True
    assert db.get(Notification, second_id).read is True
    assert db.get(Notification, already_id).read is True
    assert db.get(Notification, other_id).read is False
    feed = api.get().get_json()
    assert feed["unread_count"] == 0

    again = api.read_all()
    assert again.status_code == 204
    assert again.get_data() == b""


def test_read_all_with_no_notifications_is_204(api, db):
    resp = api.read_all()

    assert resp.status_code == 204
    assert resp.get_data() == b""
