import pytest

from app.core.config import Settings


def test_health_ok(client):
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.get_json() == {"status": "ok"}


@pytest.mark.parametrize("value", [None, "", "   "])
def test_from_env_requires_database_url(monkeypatch, value):
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "p")
    if value is None:
        monkeypatch.delenv("DATABASE_URL", raising=False)
        monkeypatch.setattr("app.core.config.load_dotenv", lambda *a, **k: None)
    else:
        monkeypatch.setenv("DATABASE_URL", value)
    with pytest.raises(RuntimeError, match="DATABASE_URL"):
        Settings.from_env()


def test_from_env_requires_firebase_project_id(monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://u:p@h:6543/db")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "")
    with pytest.raises(RuntimeError, match="FIREBASE_PROJECT_ID"):
        Settings.from_env()


def test_from_env_reads_values(monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://u:p@h:6543/db")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "proj")
    monkeypatch.setenv("FIREBASE_CREDENTIALS", "")
    s = Settings.from_env()
    assert s.database_url == "postgresql+psycopg://u:p@h:6543/db"
    assert s.firebase_project_id == "proj"
    assert s.firebase_credentials is None
    assert s.testing is False


def test_create_app_without_database_url_is_clear(monkeypatch):
    from app import create_app

    monkeypatch.setenv("DATABASE_URL", "")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "proj")
    with pytest.raises(RuntimeError, match="DATABASE_URL is not set"):
        create_app()


def _settings(testing: bool) -> Settings:
    return Settings(
        database_url="postgresql+psycopg://test:test@localhost:5432/test",
        firebase_project_id="test-project",
        firebase_credentials=None,
        testing=testing,
    )


def test_create_app_starts_dispatch_loop_outside_tests(monkeypatch):
    from app import create_app

    started = []
    monkeypatch.setattr("app.start_dispatch_loop", started.append)
    app = create_app(_settings(testing=False))
    assert started == [app]


def test_create_app_does_not_start_dispatch_loop_in_tests(monkeypatch):
    from app import create_app

    started = []
    monkeypatch.setattr("app.start_dispatch_loop", started.append, raising=False)
    create_app(_settings(testing=True))
    assert started == []
