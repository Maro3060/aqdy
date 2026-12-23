"""backfill chat titles from latest analysis contract_title

Revision ID: c8f1e3a4b902
Revises: b7e4d2c9f013
Create Date: 2026-12-20 00:00:00
"""
from typing import Sequence, Union

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "c8f1e3a4b902"
down_revision: Union[str, Sequence[str], None] = "b7e4d2c9f013"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute(
        """
        UPDATE chats c
        SET title = LEFT(TRIM(a.contract_title), 300)
        FROM (
            SELECT DISTINCT ON (chat_id)
                chat_id,
                data->>'contract_title' AS contract_title
            FROM analyses
            WHERE COALESCE(TRIM(data->>'contract_title'), '') <> ''
            ORDER BY chat_id, created_at DESC, id DESC
        ) a
        WHERE c.id = a.chat_id
          AND (c.title = 'New Chat' OR c.title IS NULL)
        """
    )


def downgrade() -> None:
    # Irreversible data backfill: prior placeholder titles ('New Chat' or NULL) are not preserved.
    pass
