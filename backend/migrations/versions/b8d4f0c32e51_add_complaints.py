"""add complaints; stop user ids being reused

Revision ID: b8d4f0c32e51
Revises: a7c3e9b21d40
"""
from alembic import op
import sqlalchemy as sa

revision = 'b8d4f0c32e51'
down_revision = 'a7c3e9b21d40'
branch_labels = None
depends_on = None


def upgrade():
    # SQLite otherwise gives a deleted user's id to the next new user,
    # who would then see that person's private complaints.
    with op.batch_alter_table('user', recreate='always',
                              table_kwargs={'sqlite_autoincrement': True}):
        pass
    op.create_table('complaint',
    sa.Column('id', sa.Integer(), nullable=False),
    sa.Column('society_id', sa.Integer(), nullable=False),
    sa.Column('author_id', sa.Integer(), nullable=False),
    sa.Column('title', sa.String(length=100), nullable=False),
    sa.Column('body', sa.Text(), nullable=False),
    sa.Column('is_private', sa.Boolean(), nullable=False),
    sa.Column('created_at', sa.DateTime(), nullable=False),
    sa.ForeignKeyConstraint(['society_id'], ['society.id'], ),
    sa.PrimaryKeyConstraint('id')
    )


def downgrade():
    op.drop_table('complaint')
