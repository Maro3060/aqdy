import pytest

from app import create_app
from app.core.config import Settings


@pytest.fixture
def settings():
    return Settings(
        database_url="postgresql+psycopg://test:test@localhost:5432/test",
        firebase_project_id="test-project",
        firebase_credentials=None,
        testing=True,
    )


@pytest.fixture
def app(settings):
    return create_app(settings)


@pytest.fixture
def client(app):
    return app.test_client()


class FakeFirebase:
    """Stands in for app.core.auth._verify: 'good-token' is valid, anything else is not."""

    def __init__(self):
        self.calls: list[str] = []
        self._next_error: Exception | None = None

    def raise_next(self, error: Exception) -> None:
        self._next_error = error

    def __call__(self, token: str) -> dict:
        from firebase_admin import auth as fb_auth

        self.calls.append(token)
        if self._next_error is not None:
            error, self._next_error = self._next_error, None
            raise error
        if token == "good-token":
            return {"uid": "user-1", "email": "u1@example.com"}
        raise fb_auth.InvalidIdTokenError("bad token")


@pytest.fixture
def fake_firebase(monkeypatch):
    fake = FakeFirebase()
    monkeypatch.setattr("app.core.auth._verify", fake)
    return fake


@pytest.fixture
def auth_header():
    return {"Authorization": "Bearer good-token"}
