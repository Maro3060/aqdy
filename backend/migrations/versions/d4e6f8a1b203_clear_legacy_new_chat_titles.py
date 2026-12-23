"""clear legacy New Chat titles with no analysis contract_title

Revision ID: d4e6f8a1b203
Revises: c8f1e3a4b902
Create Date: 2026-12-22 00:00:00
"""
from typing import Sequence, Union

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "d4e6f8a1b203"
down_revision: Union[str, Sequence[str], None] = "c8f1e3a4b902"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute(
        """
        UPDATE chats c
        SET title = NULL
        WHERE c.title = 'New Chat'
          AND NOT EXISTS (
              SELECT 1
              FROM analyses a
              WHERE a.chat_id = c.id
                AND COALESCE(TRIM(a.data->>'contract_title'), '') <> ''
          )
        """
    )


def downgrade() -> None:
    # Irreversible data cleanup: the legacy placeholder title is intentionally not restored.
    pass
