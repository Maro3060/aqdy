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
