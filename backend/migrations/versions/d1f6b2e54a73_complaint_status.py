"""complaint status

Revision ID: d1f6b2e54a73
Revises: c9e5a1d43f62
"""
from alembic import op
import sqlalchemy as sa

revision = 'd1f6b2e54a73'
down_revision = 'c9e5a1d43f62'
branch_labels = None
depends_on = None


def upgrade():
    op.add_column('complaint', sa.Column('status', sa.String(length=20),
                  nullable=False, server_default='open'))


def downgrade():
    op.drop_column('complaint', 'status')
