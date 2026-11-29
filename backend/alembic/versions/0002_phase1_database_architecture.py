"""Phase-I Database Architecture - Complete 4 Modules Schema

Revision ID: 0002_phase1_database_architecture
Revises: 0001_initial_foundation
Create Date: 2026-11-29 12:30:00.000000

"""
from typing import Sequence, Union
from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = '0002_phase1_database_architecture'
down_revision: Union[str, None] = '0001_initial_foundation'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    # --------------------------------------------------------------------------
    # 1. Module 1: Customer and Provider Profiles
    # --------------------------------------------------------------------------
    op.create_table(
        'customer_profiles',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('user_id', sa.Integer(), nullable=False),
        sa.Column('preferred_language', sa.String(length=10), server_default='en', nullable=False),
        sa.Column('default_address', sa.Text(), nullable=True),
        sa.Column('latitude', sa.Float(), nullable=True),
        sa.Column('longitude', sa.Float(), nullable=True),
        sa.Column('emergency_contact', sa.String(length=32), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('user_id')
    )
    op.create_index(op.f('ix_customer_profiles_id'), 'customer_profiles', ['id'], unique=False)
    op.create_index(op.f('ix_customer_profiles_user_id'), 'customer_profiles', ['user_id'], unique=True)

    op.create_table(
        'provider_profiles',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('user_id', sa.Integer(), nullable=False),
        sa.Column('business_name', sa.String(length=255), nullable=True),
        sa.Column('trade_license_number', sa.String(length=100), nullable=True),
        sa.Column('id_proof_type', sa.String(length=50), nullable=True),
        sa.Column('id_proof_url', sa.String(length=500), nullable=True),
        sa.Column('experience_years', sa.Float(), server_default='0.0', nullable=False),
        sa.Column('operating_city', sa.String(length=100), server_default='Chennai', nullable=False),
        sa.Column('service_radius_km', sa.Float(), server_default='15.0', nullable=False),
        sa.Column('current_latitude', sa.Float(), nullable=True),
        sa.Column('current_longitude', sa.Float(), nullable=True),
        sa.Column('is_online', sa.Boolean(), server_default=sa.false(), nullable=False),
        sa.Column('verification_status', sa.String(length=32), server_default='pending', nullable=False),
        sa.Column('average_rating', sa.Float(), server_default='5.0', nullable=False),
        sa.Column('completed_jobs_count', sa.Integer(), server_default='0', nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('user_id')
    )
    op.create_index(op.f('ix_provider_profiles_id'), 'provider_profiles', ['id'], unique=False)
    op.create_index(op.f('ix_provider_profiles_user_id'), 'provider_profiles', ['user_id'], unique=True)
    op.create_index(op.f('ix_provider_profiles_is_online'), 'provider_profiles', ['is_online'], unique=False)
    op.create_index(op.f('ix_provider_profiles_operating_city'), 'provider_profiles', ['operating_city'], unique=False)
    op.create_index(op.f('ix_provider_profiles_verification_status'), 'provider_profiles', ['verification_status'], unique=False)

    # --------------------------------------------------------------------------
    # 2. Module 2: Service Categories & Catalogue Items
    # --------------------------------------------------------------------------
    op.create_table(
        'service_categories',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('slug', sa.String(length=64), nullable=False),
        sa.Column('name', sa.String(length=128), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('icon_url', sa.String(length=255), nullable=True),
        sa.Column('display_order', sa.Integer(), server_default='0', nullable=False),
        sa.Column('is_active', sa.Boolean(), server_default=sa.true(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_service_categories_id'), 'service_categories', ['id'], unique=False)
    op.create_index(op.f('ix_service_categories_slug'), 'service_categories', ['slug'], unique=True)
    op.create_index(op.f('ix_service_categories_is_active'), 'service_categories', ['is_active'], unique=False)

    op.create_table(
        'service_items',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('category_id', sa.Integer(), nullable=False),
        sa.Column('slug', sa.String(length=64), nullable=False),
        sa.Column('name', sa.String(length=128), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('base_price', sa.Numeric(precision=10, scale=2), server_default='199.00', nullable=False),
        sa.Column('estimated_duration_minutes', sa.Integer(), server_default='60', nullable=False),
        sa.Column('is_emergency_supported', sa.Boolean(), server_default=sa.false(), nullable=False),
        sa.Column('is_active', sa.Boolean(), server_default=sa.true(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['category_id'], ['service_categories.id'], ondelete='RESTRICT'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_service_items_id'), 'service_items', ['id'], unique=False)
    op.create_index(op.f('ix_service_items_category_id'), 'service_items', ['category_id'], unique=False)
    op.create_index(op.f('ix_service_items_slug'), 'service_items', ['slug'], unique=True)
    op.create_index(op.f('ix_service_items_is_active'), 'service_items', ['is_active'], unique=False)

    # --------------------------------------------------------------------------
    # 3. Module 2: Bookings & Lifecycle Audit History
    # --------------------------------------------------------------------------
    op.create_table(
        'bookings',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('booking_reference', sa.String(length=32), nullable=False),
        sa.Column('customer_id', sa.Integer(), nullable=False),
        sa.Column('service_item_id', sa.Integer(), nullable=False),
        sa.Column('status', sa.String(length=32), server_default='requested', nullable=False),
        sa.Column('booking_type', sa.String(length=16), server_default='instant', nullable=False),
        sa.Column('scheduled_time', sa.DateTime(timezone=True), nullable=True),
        sa.Column('pickup_address', sa.Text(), nullable=False),
        sa.Column('service_latitude', sa.Float(), nullable=False),
        sa.Column('service_longitude', sa.Float(), nullable=False),
        sa.Column('problem_description', sa.Text(), nullable=True),
        sa.Column('voice_note_url', sa.String(length=500), nullable=True),
        sa.Column('problem_photo_url', sa.String(length=500), nullable=True),
        sa.Column('estimated_price', sa.Numeric(precision=10, scale=2), nullable=True),
        sa.Column('final_price', sa.Numeric(precision=10, scale=2), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['customer_id'], ['users.id'], ondelete='RESTRICT'),
        sa.ForeignKeyConstraint(['service_item_id'], ['service_items.id'], ondelete='RESTRICT'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_bookings_id'), 'bookings', ['id'], unique=False)
    op.create_index(op.f('ix_bookings_booking_reference'), 'bookings', ['booking_reference'], unique=True)
    op.create_index(op.f('ix_bookings_customer_id'), 'bookings', ['customer_id'], unique=False)
    op.create_index(op.f('ix_bookings_service_item_id'), 'bookings', ['service_item_id'], unique=False)
    op.create_index(op.f('ix_bookings_status'), 'bookings', ['status'], unique=False)

    op.create_table(
        'booking_status_history',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('booking_id', sa.Integer(), nullable=False),
        sa.Column('from_status', sa.String(length=32), nullable=True),
        sa.Column('to_status', sa.String(length=32), nullable=False),
        sa.Column('changed_by_user_id', sa.Integer(), nullable=True),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['changed_by_user_id'], ['users.id'], ondelete='SET NULL'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_booking_status_history_id'), 'booking_status_history', ['id'], unique=False)
    op.create_index(op.f('ix_booking_status_history_booking_id'), 'booking_status_history', ['booking_id'], unique=False)

    # --------------------------------------------------------------------------
    # 4. Module 3: Provider Capabilities & Job Assignments
    # --------------------------------------------------------------------------
    op.create_table(
        'provider_capabilities',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('provider_profile_id', sa.Integer(), nullable=False),
        sa.Column('service_item_id', sa.Integer(), nullable=False),
        sa.Column('experience_tier', sa.String(length=32), server_default='standard', nullable=False),
        sa.Column('custom_hourly_rate', sa.Numeric(precision=10, scale=2), nullable=True),
        sa.Column('is_certified', sa.Boolean(), server_default=sa.false(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['provider_profile_id'], ['provider_profiles.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['service_item_id'], ['service_items.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id'),
        sa.UniqueConstraint('provider_profile_id', 'service_item_id', name='uq_provider_service_capability')
    )
    op.create_index(op.f('ix_provider_capabilities_id'), 'provider_capabilities', ['id'], unique=False)
    op.create_index(op.f('ix_provider_capabilities_provider_profile_id'), 'provider_capabilities', ['provider_profile_id'], unique=False)
    op.create_index(op.f('ix_provider_capabilities_service_item_id'), 'provider_capabilities', ['service_item_id'], unique=False)

    op.create_table(
        'provider_assignments',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('booking_id', sa.Integer(), nullable=False),
        sa.Column('provider_profile_id', sa.Integer(), nullable=False),
        sa.Column('status', sa.String(length=32), server_default='offered', nullable=False),
        sa.Column('dispatch_order', sa.Integer(), server_default='1', nullable=False),
        sa.Column('offered_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('responded_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('arrived_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('completed_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('provider_notes', sa.Text(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column('updated_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['provider_profile_id'], ['provider_profiles.id'], ondelete='RESTRICT'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_provider_assignments_id'), 'provider_assignments', ['id'], unique=False)
    op.create_index(op.f('ix_provider_assignments_booking_id'), 'provider_assignments', ['booking_id'], unique=False)
    op.create_index(op.f('ix_provider_assignments_provider_profile_id'), 'provider_assignments', ['provider_profile_id'], unique=False)
    op.create_index(op.f('ix_provider_assignments_status'), 'provider_assignments', ['status'], unique=False)

    # --------------------------------------------------------------------------
    # 5. Module 4: AI/ML Matching Requests & Ranked Results
    # --------------------------------------------------------------------------
    op.create_table(
        'matching_requests',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('booking_id', sa.Integer(), nullable=False),
        sa.Column('requested_service_id', sa.Integer(), nullable=False),
        sa.Column('target_latitude', sa.Float(), nullable=False),
        sa.Column('target_longitude', sa.Float(), nullable=False),
        sa.Column('candidate_count', sa.Integer(), server_default='0', nullable=False),
        sa.Column('model_version', sa.String(length=64), server_default='random_forest_v1.0', nullable=False),
        sa.Column('execution_time_ms', sa.Float(), server_default='0.0', nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['booking_id'], ['bookings.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['requested_service_id'], ['service_items.id'], ondelete='RESTRICT'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_matching_requests_id'), 'matching_requests', ['id'], unique=False)
    op.create_index(op.f('ix_matching_requests_booking_id'), 'matching_requests', ['booking_id'], unique=False)

    op.create_table(
        'matching_results',
        sa.Column('id', sa.Integer(), autoincrement=True, nullable=False),
        sa.Column('matching_request_id', sa.Integer(), nullable=False),
        sa.Column('provider_profile_id', sa.Integer(), nullable=False),
        sa.Column('rank_score', sa.Float(), nullable=False),
        sa.Column('rank_position', sa.Integer(), nullable=False),
        sa.Column('distance_km', sa.Float(), nullable=False),
        sa.Column('rating_snapshot', sa.Float(), nullable=False),
        sa.Column('jobs_completed_snapshot', sa.Integer(), nullable=False),
        sa.Column('selected_for_dispatch', sa.Boolean(), server_default=sa.false(), nullable=False),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(['matching_request_id'], ['matching_requests.id'], ondelete='CASCADE'),
        sa.ForeignKeyConstraint(['provider_profile_id'], ['provider_profiles.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_matching_results_id'), 'matching_results', ['id'], unique=False)
    op.create_index(op.f('ix_matching_results_matching_request_id'), 'matching_results', ['matching_request_id'], unique=False)
    op.create_index(op.f('ix_matching_results_provider_profile_id'), 'matching_results', ['provider_profile_id'], unique=False)


def downgrade() -> None:
    # Reverse order drop
    op.drop_table('matching_results')
    op.drop_table('matching_requests')
    op.drop_table('provider_assignments')
    op.drop_table('provider_capabilities')
    op.drop_table('booking_status_history')
    op.drop_table('bookings')
    op.drop_table('service_items')
    op.drop_table('service_categories')
    op.drop_table('provider_profiles')
    op.drop_table('customer_profiles')
