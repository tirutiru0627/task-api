"""add unique constraint to tasks title

Revision ID: a1b2c3d4e5f6
Revises: d75b3c855332
Create Date: 2026-04-25 00:00:00.000000
"""

from typing import Sequence, Union

from alembic import op


# revision identifiers, used by Alembic.
revision: str = "a1b2c3d4e5f6"
down_revision: Union[str, None] = "d75b3c855332"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_unique_constraint("uq_tasks_title", "tasks", ["title"])


def downgrade() -> None:
    op.drop_constraint("uq_tasks_title", "tasks", type_="unique")
