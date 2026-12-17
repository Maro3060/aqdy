import importlib

from sqlalchemy import String
from sqlalchemy.dialects.postgresql import JSONB

from app.core.db import Base, load_all_models

TABLES = {
    "users", "usage", "chats", "messages", "analyses", "jobs", "reminders", "notifications", "devices",
}
FEATURES = ["me", "chat", "pdf", "history", "notifications", "reminders"]


def setup_module():
    load_all_models()


def test_all_tables_exist():
    # Subset: features may add their own tables later.
    assert TABLES <= set(Base.metadata.tables)


def test_fks_to_users_and_chats_cascade():
    fks = [
        fk
        for table in Base.metadata.tables.values()
        for fk in table.foreign_keys
        if fk.column.table.name in {"users", "chats"}
    ]
    assert len(fks) >= 10
    for fk in fks:
        assert fk.ondelete == "CASCADE", f"{fk.parent.table.name}.{fk.parent.name}"


def test_every_fk_column_is_indexed_or_leads_the_pk():
    for table in Base.metadata.tables.values():
        indexed = {idx.columns[0].name for idx in table.indexes}
        indexed |= {c.name for c in list(table.primary_key.columns)[:1]}
        indexed |= {c.name for c in table.columns if c.unique}
        for fk in table.foreign_keys:
            assert fk.parent.name in indexed, f"{table.name}.{fk.parent.name}"


def test_analysis_data_is_jsonb():
    col = Base.metadata.tables["analyses"].c.data
    assert isinstance(col.type, JSONB)
    assert col.nullable is False


def test_users_pk_is_string_uid():
    pk = list(Base.metadata.tables["users"].primary_key.columns)
    assert [c.name for c in pk] == ["id"]
    assert isinstance(pk[0].type, String)


def test_feature_packages_import():
    for name in FEATURES:
        importlib.import_module(f"app.features.{name}")


def test_create_app_registers_real_features(app):
    import importlib

    names = ["me", "chat", "pdf", "history", "notifications", "reminders"]
    for name in names:
        module = importlib.import_module(f"app.features.{name}")
        if hasattr(module, "bp"):
            assert module.bp.name in app.blueprints
    assert "health" in app.blueprints
