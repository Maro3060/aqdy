"""The real test-database fixtures in conftest.py."""

import pytest
from sqlalchemy import text

from conftest import get_test_database_url


def _count_users(db, uid):
    return db.execute(text("select count(*) from users where id = :u"), {"u": uid}).scalar()


def test_commit_inside_test_is_rolled_back_afterwards_part_1(db):
    db.execute(text("insert into users (id) values ('fixture-user')"))
    db.commit()  # a savepoint, not a real commit
    assert _count_users(db, "fixture-user") == 1


def test_commit_inside_test_is_rolled_back_afterwards_part_2(db):
    assert _count_users(db, "fixture-user") == 0


def test_schema_is_the_migrated_one(db):
    version = db.execute(text("select version_num from alembic_version")).scalar()
    assert version


def test_refuses_the_app_database(monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "postgresql+psycopg://u@h/same")
    monkeypatch.setenv("TEST_DATABASE_URL", "postgresql+psycopg://u@h/same")
    with pytest.raises(RuntimeError, match="must not be"):
        get_test_database_url()
