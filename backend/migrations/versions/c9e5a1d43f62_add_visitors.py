"""add visitors

Revision ID: c9e5a1d43f62
Revises: b8d4f0c32e51
"""
from alembic import op
import sqlalchemy as sa

revision = 'c9e5a1d43f62'
down_revision = 'b8d4f0c32e51'
branch_labels = None
depends_on = None


def upgrade():
    op.create_table('visitor',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('society_id', sa.Integer(), nullable=False),
    sa.Column('host_id', sa.Integer(), nullable=False),
    sa.Column('name', sa.String(length=80), nullable=False),
    sa.Column('phone', sa.String(length=20), nullable=False),
    sa.Column('purpose', sa.String(length=200), nullable=False),
    sa.Column('vehicle', sa.String(length=20), nullable=True),
    sa.Column('visit_date', sa.Date(), nullable=False),
    sa.ForeignKeyConstraint(['society_id'], ['society.id'], ),
    sa.PrimaryKeyConstraint('id')
    )


def downgrade():
    op.drop_table('visitor')
