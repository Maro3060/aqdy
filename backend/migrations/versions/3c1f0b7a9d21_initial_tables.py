"""initial tables

Revision ID: 3c1f0b7a9d21
Revises:
Create Date: 2026-12-17 00:00:00

"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "3c1f0b7a9d21"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _created_at() -> sa.Column:
    return sa.Column(
        "created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False
    )


def _updated_at() -> sa.Column:
    return sa.Column(
        "updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False
    )


def _fk(name: str, target: str, nullable: bool = False, type_=None) -> sa.Column:
    return sa.Column(
        name,
        type_ if type_ is not None else sa.Uuid(),
        sa.ForeignKey(target, ondelete="CASCADE"),
        nullable=nullable,
    )


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.String(128), nullable=False),
        sa.Column("email", sa.String(320), nullable=True),
        sa.Column("full_name", sa.String(200), nullable=True),
        sa.Column("gender", sa.String(10), nullable=True),
        sa.Column("age", sa.SmallInteger(), nullable=True),
        sa.Column("locale", sa.String(5), nullable=True),
        sa.Column("plan", sa.String(20), server_default="standard", nullable=False),
        _created_at(),
        _updated_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_users")),
    )
    op.create_table(
        "usage",
        _fk("user_id", "users.id", type_=sa.String(128)),
        sa.Column("period", sa.String(7), nullable=False),
        sa.Column("scans", sa.Integer(), server_default="0", nullable=False),
        sa.Column("exports", sa.Integer(), server_default="0", nullable=False),
        sa.PrimaryKeyConstraint("user_id", "period", name=op.f("pk_usage")),
    )
    op.create_table(
        "chats",
        sa.Column("id", sa.Uuid(), nullable=False),
        _fk("user_id", "users.id", type_=sa.String(128)),
        sa.Column("title", sa.String(300), nullable=True),
        _created_at(),
        _updated_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_chats")),
    )
    op.create_index("ix_chats_user_id_updated_at", "chats", ["user_id", "updated_at"])
    op.create_table(
        "messages",
        sa.Column("id", sa.Uuid(), nullable=False),
        _fk("chat_id", "chats.id"),
        sa.Column("role", sa.String(20), nullable=False),
        sa.Column("kind", sa.String(20), nullable=True),
        sa.Column("text", sa.Text(), nullable=True),
        sa.Column("file_count", sa.SmallInteger(), server_default="0", nullable=False),
        _created_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_messages")),
    )
    op.create_index(op.f("ix_messages_chat_id"), "messages", ["chat_id"])
    op.create_table(
        "analyses",
        sa.Column("id", sa.Uuid(), nullable=False),
        _fk("chat_id", "chats.id"),
        _fk("message_id", "messages.id"),
        sa.Column("schema_version", sa.String(20), nullable=False),
        sa.Column("prompt_version", sa.String(20), nullable=False),
        sa.Column("data", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("risk_level", sa.String(20), nullable=True),
        sa.Column("contract_type", sa.String(50), nullable=True),
        _created_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_analyses")),
        sa.UniqueConstraint("message_id", name=op.f("uq_analyses_message_id")),
    )
    op.create_index(op.f("ix_analyses_chat_id"), "analyses", ["chat_id"])
    op.create_table(
        "jobs",
        sa.Column("id", sa.Uuid(), nullable=False),
        _fk("user_id", "users.id", type_=sa.String(128)),
        _fk("chat_id", "chats.id"),
        _fk("message_id", "messages.id"),
        sa.Column("kind", sa.String(20), nullable=False),
        sa.Column("status", sa.String(20), server_default="queued", nullable=False),
        sa.Column("error_code", sa.String(40), nullable=True),
        _created_at(),
        _updated_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_jobs")),
    )
    op.create_index(op.f("ix_jobs_user_id"), "jobs", ["user_id"])
    op.create_index(op.f("ix_jobs_chat_id"), "jobs", ["chat_id"])
    op.create_index(op.f("ix_jobs_message_id"), "jobs", ["message_id"])
    op.create_table(
        "reminders",
        sa.Column("id", sa.Uuid(), nullable=False),
        _fk("user_id", "users.id", type_=sa.String(128)),
        _fk("chat_id", "chats.id"),
        sa.Column("name", sa.String(100), nullable=False),
        sa.Column("remind_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("sent", sa.Boolean(), server_default=sa.false(), nullable=False),
        _created_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_reminders")),
    )
    op.create_index(op.f("ix_reminders_user_id"), "reminders", ["user_id"])
    op.create_index(op.f("ix_reminders_chat_id"), "reminders", ["chat_id"])
    op.create_index("ix_reminders_sent_remind_at", "reminders", ["sent", "remind_at"])
    op.create_table(
        "notifications",
        sa.Column("id", sa.Uuid(), nullable=False),
        _fk("user_id", "users.id", type_=sa.String(128)),
        sa.Column("type", sa.String(20), nullable=False),
        _fk("chat_id", "chats.id"),
        _fk("reminder_id", "reminders.id", nullable=True),
        sa.Column("read", sa.Boolean(), server_default=sa.false(), nullable=False),
        _created_at(),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_notifications")),
    )
    op.create_index(
        "ix_notifications_user_id_created_at", "notifications", ["user_id", "created_at"]
    )
    op.create_index(op.f("ix_notifications_chat_id"), "notifications", ["chat_id"])
    op.create_index(op.f("ix_notifications_reminder_id"), "notifications", ["reminder_id"])
    op.create_table(
        "devices",
        sa.Column("token", sa.String(512), nullable=False),
        _fk("user_id", "users.id", type_=sa.String(128)),
        sa.Column("platform", sa.String(10), nullable=False),
        _created_at(),
        _updated_at(),
        sa.PrimaryKeyConstraint("token", name=op.f("pk_devices")),
    )
    op.create_index(op.f("ix_devices_user_id"), "devices", ["user_id"])


def downgrade() -> None:
    # Dropping a table drops its indexes.
    for table in (
        "devices",
        "notifications",
        "reminders",
        "jobs",
        "analyses",
        "messages",
        "chats",
        "usage",
        "users",
    ):
        op.drop_table(table)
