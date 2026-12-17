from unittest.mock import patch

from app.core import db


def test_init_db_does_not_connect(app):
    engine = app.extensions["db_engine"]
    assert engine.url.database == "test"
    assert db.session.get_bind() is engine


def test_session_removed_on_teardown(app):
    with patch.object(db.session, "remove") as remove:
        ctx = app.app_context()
        ctx.push()
        ctx.pop()
    remove.assert_called()


def test_engine_disables_prepared_statements(monkeypatch):
    # Supabase's transaction pooler does not support prepared statements.
    seen = {}

    def fake_create_engine(url, **kwargs):
        seen.update(kwargs)
        return "engine"

    monkeypatch.setattr(db, "create_engine", fake_create_engine)
    assert db.create_db_engine("postgresql+psycopg://u:p@h:6543/d") == "engine"
    assert seen["connect_args"] == {"prepare_threshold": None}
