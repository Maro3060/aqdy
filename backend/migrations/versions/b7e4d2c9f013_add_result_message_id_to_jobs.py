"""add result_message_id to jobs

Revision ID: b7e4d2c9f013
Revises: a1b2c3d4e5f6
Create Date: 2026-12-19 00:00:00
"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "b7e4d2c9f013"
down_revision: Union[str, Sequence[str], None] = "a1b2c3d4e5f6"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("jobs", sa.Column("result_message_id", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        "fk_jobs_result_message_id_messages", "jobs", "messages",
        ["result_message_id"], ["id"], ondelete="SET NULL",
    )
    op.create_index("ix_jobs_result_message_id", "jobs", ["result_message_id"])


def downgrade() -> None:
    op.drop_index("ix_jobs_result_message_id", table_name="jobs")
    op.drop_constraint("fk_jobs_result_message_id_messages", "jobs", type_="foreignkey")
    op.drop_column("jobs", "result_message_id")
