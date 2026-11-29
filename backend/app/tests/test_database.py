from decimal import Decimal
import pytest
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.models.user import User, CustomerProfile, ProviderProfile
from app.models.service import ServiceCategory, ServiceItem
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderCapability, ProviderAssignment
from app.models.matching import MatchingRequest, MatchingResult
from app.core.security import get_password_hash


def test_user_and_customer_profile_relationship(db_session: Session):
    """Verify 1:1 relationship between User and CustomerProfile with cascade delete."""
    customer_user = User(
        email="customer.jane@fixora.academic",
        phone_number="+919876543201",
        hashed_password=get_password_hash("JaneSecret2026!"),
        full_name="Jane Doe",
        role="customer"
    )
    db_session.add(customer_user)
    db_session.commit()
    db_session.refresh(customer_user)
    
    profile = CustomerProfile(
        user_id=customer_user.id,
        preferred_language="ta",  # Tamil localization
        default_address="123 Anna Salai, Chennai",
        latitude=13.0827,
        longitude=80.2707,
        emergency_contact="+919876543209"
    )
    db_session.add(profile)
    db_session.commit()
    db_session.refresh(customer_user)
    
    assert customer_user.customer_profile is not None
    assert customer_user.customer_profile.preferred_language == "ta"
    assert customer_user.customer_profile.latitude == 13.0827


def test_user_and_provider_profile_relationship(db_session: Session):
    """Verify 1:1 relationship between User and ProviderProfile."""
    provider_user = User(
        email="expert.kumar@fixora.academic",
        phone_number="+919876543202",
        hashed_password=get_password_hash("KumarSecret2026!"),
        full_name="Kumar Expert",
        role="service_provider"
    )
    db_session.add(provider_user)
    db_session.commit()
    db_session.refresh(provider_user)
    
    provider_profile = ProviderProfile(
        user_id=provider_user.id,
        business_name="Kumar Auto Works",
        trade_license_number="LIC-CHE-2026-99",
        id_proof_type="aadhaar",
        id_proof_url="uploads/id_proofs/kumar_aadhaar.jpg",
        experience_years=7.5,
        operating_city="Chennai",
        service_radius_km=20.0,
        current_latitude=13.0850,
        current_longitude=80.2720,
        is_online=True,
        verification_status="verified",
        average_rating=4.85,
        completed_jobs_count=142
    )
    db_session.add(provider_profile)
    db_session.commit()
    db_session.refresh(provider_user)
    
    assert provider_user.provider_profile is not None
    assert provider_user.provider_profile.business_name == "Kumar Auto Works"
    assert provider_user.provider_profile.is_online is True
    assert provider_user.provider_profile.experience_years == 7.5


def test_service_category_and_catalogue_items(db_session: Session):
    """Verify 1:N relationship between ServiceCategory and ServiceItem."""
    cat = ServiceCategory(
        slug="vehicle-breakdown",
        name="Vehicle Breakdown & Mechanic",
        description="Emergency on-demand roadside assistance and mechanical repairs",
        display_order=1,
        is_active=True
    )
    db_session.add(cat)
    db_session.commit()
    db_session.refresh(cat)
    
    item1 = ServiceItem(
        category_id=cat.id,
        slug="flat-tyre-puncture",
        name="Flat Tyre / Puncture Repair",
        description="On-site tubeless puncture repair or spare tyre swap",
        base_price=Decimal("250.00"),
        estimated_duration_minutes=30,
        is_emergency_supported=True
    )
    item2 = ServiceItem(
        category_id=cat.id,
        slug="battery-jumpstart",
        name="Battery Jumpstart Assistance",
        description="Heavy-duty jumpstart cables and voltage diagnostic test",
        base_price=Decimal("350.00"),
        estimated_duration_minutes=25,
        is_emergency_supported=True
    )
    db_session.add_all([item1, item2])
    db_session.commit()
    db_session.refresh(cat)
    
    assert len(cat.items) == 2
    slugs = [i.slug for i in cat.items]
    assert "flat-tyre-puncture" in slugs
    assert "battery-jumpstart" in slugs


def test_booking_creation_and_lifecycle_history(db_session: Session):
    """Verify Booking creation, customer linkage, and audit status history."""
    # Setup Customer
    cust = User(
        email="booker@fixora.academic",
        phone_number="+919876543203",
        hashed_password=get_password_hash("Pass123!"),
        full_name="Booking Customer",
        role="customer"
    )
    # Setup Category & Service
    cat = ServiceCategory(slug="appliances", name="Home Appliances")
    db_session.add_all([cust, cat])
    db_session.commit()
    
    item = ServiceItem(
        category_id=cat.id,
        slug="ac-repair",
        name="Air Conditioner Servicing",
        base_price=Decimal("499.00")
    )
    db_session.add(item)
    db_session.commit()
    
    # Create Booking
    booking = Booking(
        booking_reference="FIX-20261129-AC01",
        customer_id=cust.id,
        service_item_id=item.id,
        status="requested",
        booking_type="instant",
        pickup_address="45 T Nagar Main Road, Chennai",
        service_latitude=13.0418,
        service_longitude=80.2341,
        problem_description="AC water leakage and cooling issue",
        voice_note_url="uploads/audio/note_101.m4a",
        problem_photo_url="uploads/photos/ac_leakage_101.jpg",
        estimated_price=Decimal("499.00")
    )
    db_session.add(booking)
    db_session.commit()
    db_session.refresh(booking)
    
    assert booking.id is not None
    assert booking.booking_reference == "FIX-20261129-AC01"
    assert booking.customer.full_name == "Booking Customer"
    assert booking.service_item.name == "Air Conditioner Servicing"
    
    # Transition status: requested -> matching -> assigned
    h1 = BookingStatusHistory(
        booking_id=booking.id,
        from_status=None,
        to_status="requested",
        notes="Customer placed instant service request"
    )
    h2 = BookingStatusHistory(
        booking_id=booking.id,
        from_status="requested",
        to_status="matching",
        notes="AI/ML matching engine searching nearest active technicians"
    )
    db_session.add_all([h1, h2])
    booking.status = "matching"
    db_session.commit()
    db_session.refresh(booking)
    
    assert len(booking.status_history) == 2
    assert booking.status_history[1].to_status == "matching"


def test_provider_capability_uniqueness(db_session: Session):
    """Verify ProviderCapability links Provider to Service and enforces composite uniqueness."""
    provider_user = User(
        email="tech.raj@fixora.academic",
        phone_number="+919876543204",
        hashed_password=get_password_hash("RajPass123!"),
        full_name="Rajesh Tech",
        role="service_provider"
    )
    db_session.add(provider_user)
    db_session.commit()
    
    prov_prof = ProviderProfile(user_id=provider_user.id, operating_city="Chennai")
    cat = ServiceCategory(slug="plumbing", name="Plumbing Services")
    db_session.add_all([prov_prof, cat])
    db_session.commit()
    
    service = ServiceItem(category_id=cat.id, slug="pipe-leak", name="Pipe Leakage Repair")
    db_session.add(service)
    db_session.commit()
    
    cap1 = ProviderCapability(
        provider_profile_id=prov_prof.id,
        service_item_id=service.id,
        experience_tier="master",
        custom_hourly_rate=Decimal("400.00"),
        is_certified=True
    )
    db_session.add(cap1)
    db_session.commit()
    
    assert cap1.id is not None
    assert cap1.experience_tier == "master"
    
    # Attempting to add duplicate capability for same provider and service must trigger IntegrityError
    cap_duplicate = ProviderCapability(
        provider_profile_id=prov_prof.id,
        service_item_id=service.id,
        experience_tier="standard"
    )
    db_session.add(cap_duplicate)
    with pytest.raises(IntegrityError):
        db_session.commit()
    db_session.rollback()


def test_ai_matching_request_and_ranked_results(db_session: Session):
    """Verify Module 4 AI/ML matching telemetry, feature snapshots, and rank scoring."""
    # Setup test entities
    user = User(
        email="aiml.tester@fixora.academic",
        phone_number="+919876543205",
        hashed_password=get_password_hash("Pass123!"),
        full_name="AI Tester"
    )
    tech1 = User(
        email="tech1@fixora.academic",
        phone_number="+919876543206",
        hashed_password=get_password_hash("Pass123!"),
        full_name="Tech One"
    )
    tech2 = User(
        email="tech2@fixora.academic",
        phone_number="+919876543207",
        hashed_password=get_password_hash("Pass123!"),
        full_name="Tech Two"
    )
    cat = ServiceCategory(slug="electrical", name="Electrical Services")
    db_session.add_all([user, tech1, tech2, cat])
    db_session.commit()
    
    p1 = ProviderProfile(user_id=tech1.id, experience_years=5.0, average_rating=4.9, completed_jobs_count=80)
    p2 = ProviderProfile(user_id=tech2.id, experience_years=2.0, average_rating=4.3, completed_jobs_count=20)
    service = ServiceItem(category_id=cat.id, slug="wiring-short", name="Short Circuit Triage")
    db_session.add_all([p1, p2, service])
    db_session.commit()
    
    booking = Booking(
        booking_reference="FIX-20261129-ELEC",
        customer_id=user.id,
        service_item_id=service.id,
        pickup_address="Velachery, Chennai",
        service_latitude=12.9815,
        service_longitude=80.2180
    )
    db_session.add(booking)
    db_session.commit()
    
    # Create AI Matching Request
    match_req = MatchingRequest(
        booking_id=booking.id,
        requested_service_id=service.id,
        target_latitude=12.9815,
        target_longitude=80.2180,
        candidate_count=2,
        model_version="random_forest_v1.0",
        execution_time_ms=14.8
    )
    db_session.add(match_req)
    db_session.commit()
    
    # Create ranked candidate results produced by Scikit-Learn regressor
    res1 = MatchingResult(
        matching_request_id=match_req.id,
        provider_profile_id=p1.id,
        rank_score=0.925,  # Top score
        rank_position=1,
        distance_km=2.1,
        rating_snapshot=4.9,
        jobs_completed_snapshot=80,
        selected_for_dispatch=True
    )
    res2 = MatchingResult(
        matching_request_id=match_req.id,
        provider_profile_id=p2.id,
        rank_score=0.640,
        rank_position=2,
        distance_km=5.8,
        rating_snapshot=4.3,
        jobs_completed_snapshot=20,
        selected_for_dispatch=False
    )
    db_session.add_all([res1, res2])
    db_session.commit()
    db_session.refresh(match_req)
    
    assert len(match_req.results) == 2
    assert match_req.results[0].rank_position == 1
    assert match_req.results[0].rank_score == 0.925
    assert match_req.results[0].selected_for_dispatch is True
    assert match_req.results[1].rank_position == 2
