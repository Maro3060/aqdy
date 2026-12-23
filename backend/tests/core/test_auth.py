import pytest
from flask import g

from app.core.auth import require_auth


@pytest.fixture
def auth_app(app):
    @app.get("/t/me")
    @require_auth
    def me():
        return {"uid": g.user_id, "email": g.token_email}

    app.config["PROPAGATE_EXCEPTIONS"] = False
    return app


@pytest.fixture
def auth_client(auth_app):
    return auth_app.test_client()


def _code(resp):
    assert resp.mimetype == "application/json"
    return resp.get_json()["error"]["code"]


def test_no_header_is_401_and_verify_not_called(auth_client, fake_firebase):
    resp = auth_client.get("/t/me")
    assert resp.status_code == 401
    assert _code(resp) == "unauthorized"
    assert fake_firebase.calls == []


@pytest.mark.parametrize("header", ["Basic abc", "Bearer ", "Bearer", "Bearer  ", "good-token"])
def test_malformed_header_is_401(auth_client, fake_firebase, header):
    resp = auth_client.get("/t/me", headers={"Authorization": header})
    assert resp.status_code == 401
    assert _code(resp) == "unauthorized"


def test_bad_token_is_401(auth_client, fake_firebase):
    resp = auth_client.get("/t/me", headers={"Authorization": "Bearer bad"})
    assert resp.status_code == 401
    assert _code(resp) == "unauthorized"


def test_good_token_sets_user(auth_client, fake_firebase, auth_header):
    resp = auth_client.get("/t/me", headers=auth_header)
    assert resp.status_code == 200
    assert resp.get_json() == {"uid": "user-1", "email": "u1@example.com"}
    assert fake_firebase.calls == ["good-token"]


def test_lowercase_bearer_accepted(auth_client, fake_firebase):
    resp = auth_client.get("/t/me", headers={"Authorization": "bearer good-token"})
    assert resp.status_code == 200
    assert resp.get_json()["uid"] == "user-1"


def test_expired_token_is_401(auth_client, fake_firebase):
    from firebase_admin import auth as fb_auth

    fake_firebase.raise_next(fb_auth.ExpiredIdTokenError("expired", cause=None))
    resp = auth_client.get("/t/me", headers={"Authorization": "Bearer good-token"})
    assert resp.status_code == 401
    assert _code(resp) == "unauthorized"


def test_revoked_token_is_401(auth_client, fake_firebase):
    from firebase_admin import auth as fb_auth

    fake_firebase.raise_next(fb_auth.RevokedIdTokenError("revoked"))
    resp = auth_client.get("/t/me", headers={"Authorization": "Bearer good-token"})
    assert resp.status_code == 401


def test_value_error_is_401(auth_client, fake_firebase):
    fake_firebase.raise_next(ValueError("malformed"))
    resp = auth_client.get("/t/me", headers={"Authorization": "Bearer good-token"})
    assert resp.status_code == 401


def test_non_firebase_failure_is_500_without_text(auth_client, fake_firebase):
    fake_firebase.raise_next(RuntimeError("cert fetch failed"))
    resp = auth_client.get("/t/me", headers={"Authorization": "Bearer good-token"})
    assert resp.status_code == 500
    assert _code(resp) == "internal"
    assert "cert fetch failed" not in resp.get_data(as_text=True)


def test_bad_credentials_file_is_500_not_401(app, tmp_path, monkeypatch):
    import dataclasses

    import firebase_admin

    bad = tmp_path / "sa.json"
    bad.write_text("{not json")
    app.config["SETTINGS"] = dataclasses.replace(app.config["SETTINGS"], firebase_credentials=str(bad))
    app.config["PROPAGATE_EXCEPTIONS"] = False
    monkeypatch.setattr(firebase_admin, "_apps", {})

    @app.get("/t/me2")
    @require_auth
    def me2():
        return {"uid": g.user_id}

    resp = app.test_client().get("/t/me2", headers={"Authorization": "Bearer some-token"})
    assert resp.status_code == 500
    assert _code(resp) == "internal"


def test_firebase_app_uses_project_id_without_credentials(app, monkeypatch):
    import firebase_admin

    from app.core import auth

    monkeypatch.setattr(firebase_admin, "_apps", {})
    with app.app_context():
        fb_app = auth.firebase_app()
    assert fb_app.project_id == "test-project"


def test_firebase_app_is_one_shared_app(app, monkeypatch):
    """Features (e.g. FCM sending) reuse the same Firebase Admin app as the token check."""
    import firebase_admin

    from app.core import auth

    monkeypatch.setattr(firebase_admin, "_apps", {})
    with app.app_context():
        assert auth.firebase_app() is auth.firebase_app()


def test_token_check_works_without_any_google_credentials(app, monkeypatch):
    """No FIREBASE_CREDENTIALS and no Application Default Credentials on the machine: a bad
    token is still a 401. Checking a token needs only the project id, never a credential."""
    import firebase_admin
    import google.auth
    from google.auth.exceptions import DefaultCredentialsError

    def no_adc(*args, **kwargs):
        raise DefaultCredentialsError("no default credentials")

    monkeypatch.setattr(google.auth, "default", no_adc)
    monkeypatch.setattr(firebase_admin, "_apps", {})
    app.config["PROPAGATE_EXCEPTIONS"] = False

    @app.get("/t/me3")
    @require_auth
    def me3():
        return {"uid": g.user_id}

    resp = app.test_client().get("/t/me3", headers={"Authorization": "Bearer not-a-jwt"})
    assert resp.status_code == 401
