"""integra historicos frontend e main

Revision ID: 0321a027572b
Revises: 39592e615423, 5dae80d669d0
Create Date: 2026-11-28 15:01:33.624720

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = '0321a027572b'
down_revision: Union[str, Sequence[str], None] = ('39592e615423', '5dae80d669d0')
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    pass


def downgrade() -> None:
    """Downgrade schema."""
    pass
