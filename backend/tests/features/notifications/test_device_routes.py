import pytest
from sqlalchemy import func, select

from app.features.me.models import User
from app.features.notifications.models import Device

UID = "user-1"
OTHER_UID = "user-2"


@pytest.fixture
def api(client, fake_firebase, auth_header, db):
    class Api:
        def post(self, body):
            return client.post("/v1/devices", headers=auth_header, json=body)

        def delete(self, path):
            return client.delete(f"/v1/devices/{path}", headers=auth_header)

    return Api()


def _device(db, token):
    db.expire_all()
    return db.get(Device, token)


def _seed_user(db, user_id=UID):
    db.add(User(id=user_id, email=f"{user_id}@example.com"))
    db.commit()


def test_post_and_delete_require_auth(client, db):
    post = client.post(
        "/v1/devices", json={"token": "token-1", "platform": "android"}
    )
    delete = client.delete("/v1/devices/token-1")

    assert post.status_code == 401
    assert post.get_json()["error"]["code"] == "unauthorized"
    assert delete.status_code == 401
    assert delete.get_json()["error"]["code"] == "unauthorized"
    assert _device(db, "token-1") is None


@pytest.mark.parametrize(
    "body",
    [
        {},
        {"token": "token-1"},
        {"platform": "android"},
        {"token": "token-1", "platform": "android", "extra": True},
        {"token": None, "platform": "android"},
        {"token": 12, "platform": "android"},
        {"token": "", "platform": "android"},
        {"token": "   ", "platform": "android"},
        {"token": "x" * 513, "platform": "android"},
        {"token": "token-1", "platform": None},
        {"token": "token-1", "platform": 1},
        {"token": "token-1", "platform": "windows"},
        {"token": "token-1", "platform": "ANDROID"},
    ],
)
def test_post_rejects_invalid_bodies(api, db, body):
    resp = api.post(body)

    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"
    assert db.scalar(select(func.count()).select_from(Device)) == 0


def test_post_rejects_missing_or_non_object_json(client, auth_header, fake_firebase, db):
    for kwargs in (
        {},
        {"data": "not-json", "content_type": "application/json"},
        {"data": "null", "content_type": "application/json"},
        {"data": "[]", "content_type": "application/json"},
    ):
        resp = client.post("/v1/devices", headers=auth_header, **kwargs)
        assert resp.status_code == 400
        assert resp.get_json()["error"]["code"] == "validation_failed"
    assert db.scalar(select(func.count()).select_from(Device)) == 0


def test_post_registers_device_creates_user_and_updates_platform(api, db):
    first = api.post({"token": "token-1", "platform": "android"})

    assert first.status_code == 204
    assert first.get_data() == b""
    row = _device(db, "token-1")
    assert row.user_id == UID
    assert row.platform == "android"
    db.expire_all()
    user = db.get(User, UID)
    assert user is not None
    assert user.email == "u1@example.com"

    second = api.post({"token": "token-1", "platform": "ios"})

    assert second.status_code == 204
    row = _device(db, "token-1")
    assert row.user_id == UID
    assert row.platform == "ios"
    assert db.scalar(select(func.count()).select_from(Device)) == 1


def test_post_moves_a_token_from_another_user_to_the_caller(api, db):
    _seed_user(db, OTHER_UID)
    db.add_all(
        [
            Device(token="shared-token", user_id=OTHER_UID, platform="ios"),
            Device(token="other-token", user_id=OTHER_UID, platform="android"),
        ]
    )
    db.commit()

    resp = api.post({"token": "shared-token", "platform": "android"})

    assert resp.status_code == 204
    moved = _device(db, "shared-token")
    assert moved.user_id == UID
    assert moved.platform == "android"
    unchanged = _device(db, "other-token")
    assert unchanged.user_id == OTHER_UID
    assert unchanged.platform == "android"
    assert db.scalar(select(func.count()).select_from(Device)) == 2


def test_delete_removes_only_the_callers_token(api, db):
    _seed_user(db)
    db.add(Device(token="token-1", user_id=UID, platform="android"))
    db.commit()

    resp = api.delete("token-1")

    assert resp.status_code == 204
    assert resp.get_data() == b""
    assert _device(db, "token-1") is None


def test_delete_unknown_token_is_204(api, db):
    resp = api.delete("never-registered")

    assert resp.status_code == 204
    assert resp.get_data() == b""


def test_delete_another_users_token_is_204_and_keeps_it(api, db):
    _seed_user(db, OTHER_UID)
    db.add(Device(token="foreign-token", user_id=OTHER_UID, platform="ios"))
    db.commit()

    resp = api.delete("foreign-token")

    assert resp.status_code == 204
    row = _device(db, "foreign-token")
    assert row is not None
    assert row.user_id == OTHER_UID
    assert row.platform == "ios"


def test_delete_accepts_percent_encoded_slash_and_space(api, db):
    token = "token/with space"
    _seed_user(db)
    db.add(Device(token=token, user_id=UID, platform="android"))
    db.commit()

    resp = api.delete("token%2Fwith%20space")

    assert resp.status_code == 204
    assert _device(db, token) is None
