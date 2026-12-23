from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from alembic.script import ScriptDirectory

from app.core.db import Base, load_all_models

BACKEND = Path(__file__).resolve().parents[2]


@pytest.fixture
def alembic_cfg(monkeypatch):
    monkeypatch.chdir(BACKEND)
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://test:test@localhost:5432/test")
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "test-project")
    return Config(str(BACKEND / "alembic.ini"))


def test_single_head(alembic_cfg):
    assert len(ScriptDirectory.from_config(alembic_cfg).get_heads()) == 1


def test_offline_sql_clears_legacy_new_chat_titles(alembic_cfg, capsys):
    command.upgrade(alembic_cfg, "head", sql=True)
    sql = capsys.readouterr().out

    assert "UPDATE chats c" in sql
    assert "SET title = NULL" in sql
    assert "c.title = 'New Chat'" in sql


def test_offline_sql_has_all_tables_and_cascades(alembic_cfg, capsys):
    command.upgrade(alembic_cfg, "head", sql=True)
    sql = capsys.readouterr().out

    load_all_models()
    for name in Base.metadata.tables:
        assert f"CREATE TABLE {name} " in sql, name
    cascading = [
        fk
        for table in Base.metadata.tables.values()
        for fk in table.foreign_keys
        if fk.column.table.name in {"users", "chats"}
    ]
    assert sql.count("ON DELETE CASCADE") >= len(cascading)
