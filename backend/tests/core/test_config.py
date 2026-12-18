import pytest

from app.core.config import Settings

PLAN_VARS = ("PLAN_STANDARD_SCANS", "PLAN_STANDARD_EXPORTS", "PLAN_PRO_SCANS", "PLAN_PRO_EXPORTS")


@pytest.fixture
def env(monkeypatch):
    monkeypatch.setattr("app.core.config.load_dotenv", lambda *a, **k: None)
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://u:p@h:6543/db")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "proj")
    for name in PLAN_VARS:
        monkeypatch.delenv(name, raising=False)
    return monkeypatch


def test_plan_limit_defaults(env):
    s = Settings.from_env()
    assert (s.plan_standard_scans, s.plan_standard_exports) == (10, 5)
    assert (s.plan_pro_scans, s.plan_pro_exports) == (None, None)


def test_plan_limits_from_env(env):
    env.setenv("PLAN_STANDARD_SCANS", "3")
    env.setenv("PLAN_STANDARD_EXPORTS", " 0 ")
    env.setenv("PLAN_PRO_SCANS", "100")
    env.setenv("PLAN_PRO_EXPORTS", "")
    s = Settings.from_env()
    assert (s.plan_standard_scans, s.plan_standard_exports) == (3, 0)
    assert (s.plan_pro_scans, s.plan_pro_exports) == (100, None)


def test_empty_standard_limit_means_unlimited(env):
    env.setenv("PLAN_STANDARD_SCANS", "  ")
    assert Settings.from_env().plan_standard_scans is None


@pytest.mark.parametrize("value", ["abc", "-1", "2.5"])
def test_bad_plan_limit_fails_at_startup(env, value):
    env.setenv("PLAN_PRO_EXPORTS", value)
    with pytest.raises(RuntimeError, match="PLAN_PRO_EXPORTS"):
        Settings.from_env()


def test_settings_constructor_keeps_defaults():
    s = Settings(database_url="x", firebase_project_id="p")
    assert (s.plan_standard_scans, s.plan_standard_exports) == (10, 5)
    assert (s.plan_pro_scans, s.plan_pro_exports) == (None, None)
