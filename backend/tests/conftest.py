import os
from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from dotenv import dotenv_values

from app import create_app
from app.core import db as core_db
from app.core.config import Settings

BACKEND = Path(__file__).resolve().parents[1]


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


# --- Real test database (docs/tasks/feature/me/b2-me.md) -------------------------------------------------
# Tests that use `db` run against TEST_DATABASE_URL (env, else backend/.env), never DATABASE_URL.
# Without it they are skipped. Each test runs in a transaction that is rolled back.


def _env_value(name: str) -> str | None:
    value = os.environ.get(name, "").strip()
    if not value:
        value = (dotenv_values(BACKEND / ".env").get(name) or "").strip()
    return value or None


def get_test_database_url() -> str | None:
    """TEST_DATABASE_URL, or None. Refuses the app's own DATABASE_URL."""
    url = _env_value("TEST_DATABASE_URL")
    if url is not None and url == _env_value("DATABASE_URL"):
        raise RuntimeError("TEST_DATABASE_URL must not be the app's DATABASE_URL")
    return url




@pytest.fixture(scope="session")
def db_engine():
    url = get_test_database_url()
    if url is None:
        pytest.skip("TEST_DATABASE_URL not set")
    cfg = Config(str(BACKEND / "alembic.ini"))
    with pytest.MonkeyPatch.context() as mp:
        mp.chdir(BACKEND)
        mp.setenv("DATABASE_URL", url)  # real env wins over backend/.env in Settings.from_env
        mp.setenv("FIREBASE_PROJECT_ID", "test-project")
        command.downgrade(cfg, "base")
        command.upgrade(cfg, "head")
    engine = core_db.create_db_engine(url)
    yield engine
    engine.dispose()


@pytest.fixture
def db(app, db_engine):
    """The app's session, bound to one connection whose transaction is rolled back after the test.
    Commits in the code under test become savepoints."""
    conn = db_engine.connect()
    trans = conn.begin()
    core_db.session.remove()
    core_db.session.configure(bind=conn, join_transaction_mode="create_savepoint")
    yield core_db.session
    core_db.session.remove()
    core_db.session.configure(bind=None, join_transaction_mode="conservative_savepoint")
    trans.rollback()
    conn.close()
