"""add file_paths to jobs

Revision ID: a1b2c3d4e5f6
Revises: 3c1f0b7a9d21
Create Date: 2026-12-18 00:00:00
"""
from typing import Sequence, Union

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "a1b2c3d4e5f6"
down_revision: Union[str, Sequence[str], None] = "3c1f0b7a9d21"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "jobs",
        sa.Column("file_paths", sa.String(1000), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("jobs", "file_paths")
