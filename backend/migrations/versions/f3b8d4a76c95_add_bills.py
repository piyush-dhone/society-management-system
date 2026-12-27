"""add maintenance bills

Revision ID: f3b8d4a76c95
Revises: e2a7c3f65b84
"""
from alembic import op
import sqlalchemy as sa

revision = 'f3b8d4a76c95'
down_revision = 'e2a7c3f65b84'
branch_labels = None
depends_on = None


def upgrade():
    op.create_table('bill',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('society_id', sa.Integer(), nullable=False),
    sa.Column('resident_id', sa.Integer(), nullable=False),
    sa.Column('title', sa.String(length=100), nullable=False),
    sa.Column('amount', sa.Integer(), nullable=False),
    sa.Column('due_date', sa.Date(), nullable=False),
    sa.Column('paid', sa.Boolean(), nullable=False),
    sa.ForeignKeyConstraint(['society_id'], ['society.id'], ),
    sa.PrimaryKeyConstraint('id')
    )


def downgrade():
    op.drop_table('bill')
