"""/v1/me routes against docs/api-contract.md ("Profile", "Plans"), on the real test database."""

from datetime import datetime, timezone

import pytest
from sqlalchemy import func, select, text

from app.features.chat.models import Analysis, Chat, Job, Message
from app.features.me.models import Usage, User
from app.features.me.services.limits import current_period
from app.features.notifications.models import Device, Notification
from app.features.reminders.models import Reminder

UID = "user-1"  # FakeFirebase: "good-token" -> uid user-1, email u1@example.com


@pytest.fixture
def api(client, fake_firebase, auth_header, db):
    """Authenticated client on the test database."""

    class Api:
        def get(self, path="/v1/me"):
            return client.get(path, headers=auth_header)

        def put(self, path="/v1/me", **kwargs):
            return client.put(path, headers=auth_header, **kwargs)

        def delete(self, path="/v1/me"):
            return client.delete(path, headers=auth_header)

    return Api()


def _user(db):
    db.expire_all()
    return db.get(User, UID)


def _profile(**overrides):
    body = {
        "uid": UID,
        "email": "u1@example.com",
        "full_name": None,
        "gender": None,
        "age": None,
        "locale": None,
        "plan": "standard",
        "usage": {
            "period": current_period(),
            "scans": 0,
            "scans_limit": 10,
            "exports": 0,
            "exports_limit": 5,
        },
    }
    body.update(overrides)
    return body


# --- auth --------------------------------------------------------------------------------------------


@pytest.mark.parametrize(
    "method,path",
    [("get", "/v1/me"), ("put", "/v1/me"), ("delete", "/v1/me"), ("put", "/v1/me/plan")],
)
def test_every_route_needs_a_token(client, fake_firebase, method, path):
    resp = getattr(client, method)(path)
    assert resp.status_code == 401
    assert resp.get_json()["error"]["code"] == "unauthorized"


# --- GET ---------------------------------------------------------------------------------------------


def test_get_first_call_creates_the_user(api, db):
    resp = api.get()
    assert resp.status_code == 200
    assert resp.get_json() == _profile()
    assert _user(db).email == "u1@example.com"


def test_get_returns_stored_fields_and_usage(api, db):
    db.add(User(id=UID, email="old@example.com", full_name="Mona", gender="female", age=30, locale="ar"))
    db.flush()  # no ORM relationships: insert the user before the rows that point to it
    db.add(Usage(user_id=UID, period=current_period(), scans=3, exports=1))
    db.flush()
    body = api.get().get_json()
    assert body == _profile(
        email="old@example.com",
        full_name="Mona",
        gender="female",
        age=30,
        locale="ar",
        usage={**_profile()["usage"], "scans": 3, "exports": 1},
    )


def test_get_fills_a_missing_email(api, db):
    db.add(User(id=UID))
    db.flush()
    assert api.get().get_json()["email"] == "u1@example.com"
    assert _user(db).email == "u1@example.com"


def test_get_pro_has_null_limits(api, db):
    db.add(User(id=UID, plan="pro"))
    db.flush()
    usage = api.get().get_json()["usage"]
    assert usage["scans_limit"] is None and usage["exports_limit"] is None


# --- PUT ---------------------------------------------------------------------------------------------


def test_put_updates_and_returns_the_profile(api, db):
    resp = api.put(json={"full_name": "Omar Ali", "gender": "male", "age": 13, "locale": "en"})
    assert resp.status_code == 200
    assert resp.get_json() == _profile(full_name="Omar Ali", gender="male", age=13, locale="en")
    user = _user(db)
    assert (user.full_name, user.gender, user.age, user.locale) == ("Omar Ali", "male", 13, "en")


def test_put_changes_only_the_given_fields(api, db):
    db.add(User(id=UID, email="u1@example.com", full_name="Mona", age=30, locale="ar"))
    db.flush()
    body = api.put(json={"age": 120}).get_json()
    assert (body["full_name"], body["age"], body["locale"]) == ("Mona", 120, "ar")


def test_put_can_clear_nullable_fields(api, db):
    db.add(User(id=UID, full_name="Mona", gender="female", age=30))
    db.flush()
    body = api.put(json={"full_name": None, "gender": None, "age": None}).get_json()
    assert (body["full_name"], body["gender"], body["age"]) == (None, None, None)


@pytest.mark.parametrize(
    "body",
    [
        {},
        {"nickname": "x"},
        {"full_name": "Mona", "plan": "pro"},
        {"full_name": 5},
        {"full_name": "x" * 201},
        {"gender": "other"},
        {"age": 12},
        {"age": 121},
        {"age": "30"},
        {"age": 30.5},
        {"age": True},
        {"locale": "fr"},
        {"locale": None},
        ["full_name"],
        "Mona",
    ],
)
def test_put_rejects_bad_bodies_and_saves_nothing(api, db, body):
    resp = api.put(json=body)
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"
    assert _user(db) is None


def test_put_rejects_a_non_json_body(api, db):
    resp = api.put(data="full_name=Mona", content_type="application/x-www-form-urlencoded")
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


def test_put_accepts_a_200_char_name(api):
    assert api.put(json={"full_name": "x" * 200}).status_code == 200


# --- PUT /plan ---------------------------------------------------------------------------------------


def test_put_plan_switches_the_plan(api, db):
    resp = api.put("/v1/me/plan", json={"plan": "pro"})
    assert resp.status_code == 200
    body = resp.get_json()
    assert body["plan"] == "pro"
    assert body["usage"]["scans_limit"] is None
    assert _user(db).plan == "pro"
    assert api.put("/v1/me/plan", json={"plan": "standard"}).get_json()["plan"] == "standard"


@pytest.mark.parametrize("body", [{}, {"plan": "gold"}, {"plan": None}, {"plan": "pro", "x": 1}, "pro"])
def test_put_plan_rejects_bad_bodies(api, db, body):
    resp = api.put("/v1/me/plan", json=body)
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"
    assert _user(db) is None


# --- DELETE ------------------------------------------------------------------------------------------


def test_delete_removes_the_user_and_all_their_data(api, db):
    db.add(User(id=UID))
    db.flush()  # no ORM relationships: insert the user before the rows that point to it
    db.add(Usage(user_id=UID, period=current_period(), scans=1))
    chat = Chat(user_id=UID, title="t")
    db.add(chat)
    db.flush()
    msg = Message(chat_id=chat.id, role="user", kind="analysis")
    db.add(msg)
    db.flush()
    db.add(Analysis(chat_id=chat.id, message_id=msg.id, schema_version="1", prompt_version="1", data={}))
    db.add(Job(user_id=UID, chat_id=chat.id, message_id=msg.id, kind="analysis"))
    reminder = Reminder(user_id=UID, chat_id=chat.id, name="r", remind_at=datetime.now(timezone.utc))
    db.add(reminder)
    db.flush()
    db.add(Notification(user_id=UID, type="reminder", chat_id=chat.id, reminder_id=reminder.id))
    db.add(Device(token="fcm-token-1", user_id=UID, platform="android"))
    db.flush()

    resp = api.delete()
    assert resp.status_code == 204
    assert resp.data == b""
    db.expire_all()
    for model in (User, Usage, Chat, Message, Analysis, Job, Reminder, Notification, Device):
        assert db.execute(select(func.count()).select_from(model)).scalar() == 0, model.__name__


def test_delete_without_a_row_is_204(api, db):
    resp = api.delete()
    assert resp.status_code == 204
    assert db.execute(text("select count(*) from users")).scalar() == 0
