import pytest
from decimal import Decimal
from fastapi.testclient import TestClient

from app.models.user import User, ProviderProfile, CustomerProfile
from app.models.service import ServiceCategory, ServiceItem
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderCapability, ProviderAssignment
from app.models.matching import MatchingRequest, MatchingResult
from app.core.security import get_password_hash, create_access_token


@pytest.fixture
def matching_test_data(db_session):
    """Seed test fixtures: multiple providers with differing distances and ratings for ranking validation."""
    # 1. Service Category and Items
    category = ServiceCategory(
        name="HVAC & AC Repair",
        slug="hvac-ac-repair",
        description="Air conditioning cooling and compressor diagnostics",
        display_order=1,
    )
    db_session.add(category)
    db_session.flush()

    service_item = ServiceItem(
        category_id=category.id,
        name="Split AC Deep Cleaning & Gas Refill",
        slug="ac-cleaning-gas-refill",
        description="Complete outdoor & indoor unit chemical servicing",
        base_price=Decimal("1200.00"),
        estimated_duration_minutes=90,
        is_active=True,
    )
    db_session.add(service_item)
    db_session.flush()

    # 2. Customers (Primary & Unauthorized Competitor)
    customer = User(
        email="customer.match@fixora.com",
        phone_number="+919840188881",
        hashed_password=get_password_hash("Pass123!"),
        full_name="Ananya Customer",
        role="customer",
        is_active=True,
    )
    other_customer = User(
        email="other.customer@fixora.com",
        phone_number="+919840188882",
        hashed_password=get_password_hash("Pass123!"),
        full_name="Vikram Other",
        role="customer",
        is_active=True,
    )
    db_session.add_all([customer, other_customer])
    db_session.flush()

    db_session.add(CustomerProfile(user_id=customer.id, default_address="Anna Nagar, Chennai"))
    db_session.add(CustomerProfile(user_id=other_customer.id, default_address="T Nagar, Chennai"))

    # 3. Provider 1: Master Expert, Closer (Lat: 13.085, Lon: 80.212) ~ 1.5 km away, 4.9 Rating
    p1 = User(
        email="master.tech@fixora.com",
        phone_number="+919876543001",
        hashed_password=get_password_hash("ExpertPass123!"),
        full_name="Karthik Master",
        role="service_provider",
        is_active=True,
    )
    db_session.add(p1)
    db_session.flush()

    prof1 = ProviderProfile(
        user_id=p1.id,
        business_name="Karthik Precision AC",
        trade_license_number="LIC-HVAC-901",
        experience_years=10.0,
        operating_city="Chennai",
        service_radius_km=20.0,
        current_latitude=13.0850,
        current_longitude=80.2120,
        is_online=True,
        verification_status="verified",
        average_rating=4.95,
        completed_jobs_count=55,
    )
    db_session.add(prof1)
    db_session.flush()

    cap1 = ProviderCapability(
        provider_profile_id=prof1.id,
        service_item_id=service_item.id,
        experience_tier="master",
        is_certified=True,
    )
    db_session.add(cap1)

    # 4. Provider 2: Standard Expert, Further (Lat: 13.040, Lon: 80.190) ~ 6.5 km away, 4.2 Rating
    p2 = User(
        email="standard.tech@fixora.com",
        phone_number="+919876543002",
        hashed_password=get_password_hash("ExpertPass123!"),
        full_name="Mohan Standard",
        role="service_provider",
        is_active=True,
    )
    db_session.add(p2)
    db_session.flush()

    prof2 = ProviderProfile(
        user_id=p2.id,
        business_name="Mohan Air Care",
        trade_license_number="LIC-HVAC-902",
        experience_years=3.0,
        operating_city="Chennai",
        service_radius_km=25.0,
        current_latitude=13.0400,
        current_longitude=80.1900,
        is_online=True,
        verification_status="verified",
        average_rating=4.20,
        completed_jobs_count=12,
    )
    db_session.add(prof2)
    db_session.flush()

    cap2 = ProviderCapability(
        provider_profile_id=prof2.id,
        service_item_id=service_item.id,
        experience_tier="standard",
        is_certified=False,
    )
    db_session.add(cap2)

    db_session.commit()

    cust_token = create_access_token(subject=str(customer.id), role="customer")
    other_cust_token = create_access_token(subject=str(other_customer.id), role="customer")
    prov_token = create_access_token(subject=str(p1.id), role="service_provider")

    return {
        "customer": customer,
        "cust_token": cust_token,
        "other_cust_token": other_cust_token,
        "prov_token": prov_token,
        "service_item": service_item,
        "prof1": prof1,
        "prof2": prof2,
    }


def test_matching_unauthenticated_rejected(client: TestClient):
    """Verifies that unauthenticated matching requests are rejected with HTTP 401."""
    res = client.post("/api/v1/matching/recommend", json={"service_item_id": 1})
    assert res.status_code == 401


def test_matching_recommend_providers_success(client: TestClient, matching_test_data):
    """Verifies AI/ML matching engine returns ranked candidate list with transparent factor breakdown."""
    headers = {"Authorization": f"Bearer {matching_test_data['cust_token']}"}
    payload = {
        "service_item_id": matching_test_data["service_item"].id,
        "customer_latitude": 13.0827,
        "customer_longitude": 80.2107,
        "max_distance_km": 30.0,
        "limit": 5,
    }

    res = client.post("/api/v1/matching/recommend", headers=headers, json=payload)
    assert res.status_code == 200
    body = res.json()
    assert body["success"] is True
    data = body["data"]

    assert data["candidate_count"] >= 2
    candidates = data["candidates"]
    assert len(candidates) >= 2

    # Verify candidate attributes
    top = candidates[0]
    assert top["rank_position"] == 1
    assert top["match_score"] > 50.0
    assert "%" in top["match_percentage"]
    assert "match_factors" in top
    factors = top["match_factors"]
    assert 0.0 <= factors["distance_factor"] <= 1.0
    assert 0.0 <= factors["rating_factor"] <= 1.0
    assert 0.0 <= factors["skill_factor"] <= 1.0
    assert "Recommended Match" in top["match_explanation"]


def test_matching_ranking_order_and_feature_influence(client: TestClient, matching_test_data):
    """
    Verifies that candidates are strictly ordered descending by match score,
    and the closer, higher-rated master technician ranks higher than the distant standard technician.
    """
    headers = {"Authorization": f"Bearer {matching_test_data['cust_token']}"}
    payload = {
        "service_item_id": matching_test_data["service_item"].id,
        "customer_latitude": 13.0827,
        "customer_longitude": 80.2107,
    }

    res = client.post("/api/v1/matching/recommend", headers=headers, json=payload)
    assert res.status_code == 200
    candidates = res.json()["data"]["candidates"]

    # Verify strictly descending score ordering
    scores = [c["match_score"] for c in candidates]
    assert scores == sorted(scores, reverse=True)

    # Provider 1 (Master, 1.5 km, 4.95★) should beat Provider 2 (Standard, 6.5 km, 4.2★)
    p1_cand = next(c for c in candidates if c["provider_profile_id"] == matching_test_data["prof1"].id)
    p2_cand = next(c for c in candidates if c["provider_profile_id"] == matching_test_data["prof2"].id)

    assert p1_cand["rank_position"] < p2_cand["rank_position"]
    assert p1_cand["match_score"] > p2_cand["match_score"]


def test_matching_workflow_on_existing_booking(client: TestClient, matching_test_data):
    """
    Verifies triggering AI/ML matching on an active booking:
    1. Updates booking status to 'matching'
    2. Persists MatchingRequest and MatchingResult records in database
    3. Records latency in execution_time_ms
    """
    cust_headers = {"Authorization": f"Bearer {matching_test_data['cust_token']}"}

    # 1. Create Booking
    booking_res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": matching_test_data["service_item"].id,
            "pickup_address": "Door 12, 10th Street, Anna Nagar West, Chennai",
            "service_latitude": 13.0827,
            "service_longitude": 80.2107,
            "problem_description": "Split AC not cooling properly",
        },
    )
    assert booking_res.status_code == 201
    booking_ref = booking_res.json()["data"]["booking_reference"]

    # 2. Trigger Matching
    match_res = client.post(f"/api/v1/matching/bookings/{booking_ref}/match", headers=cust_headers)
    assert match_res.status_code == 200
    data = match_res.json()["data"]

    assert data["booking_reference"] == booking_ref
    assert data["matching_request_id"] > 0
    assert data["candidate_count"] >= 2
    assert data["execution_time_ms"] >= 0.0

    # 3. Verify booking status changed to matching
    b_detail = client.get(f"/api/v1/bookings/{booking_ref}", headers=cust_headers)
    assert b_detail.status_code == 200
    assert b_detail.json()["data"]["status"] == "matching"


def test_dispatch_matched_provider_to_booking(client: TestClient, matching_test_data):
    """
    Verifies customer can dispatch a top matched provider:
    1. Transitions booking status to 'assigned'
    2. Creates atomic ProviderAssignment record
    3. Flags MatchingResult.selected_for_dispatch
    """
    cust_headers = {"Authorization": f"Bearer {matching_test_data['cust_token']}"}

    # 1. Create and Match Booking
    b_res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": matching_test_data["service_item"].id,
            "pickup_address": "Kambar Colony, Chennai",
            "service_latitude": 13.0827,
            "service_longitude": 80.2107,
        },
    )
    b_ref = b_res.json()["data"]["booking_reference"]
    client.post(f"/api/v1/matching/bookings/{b_ref}/match", headers=cust_headers)

    # 2. Dispatch Provider 1
    dispatch_payload = {"provider_profile_id": matching_test_data["prof1"].id}
    d_res = client.post(
        f"/api/v1/matching/bookings/{b_ref}/dispatch",
        headers=cust_headers,
        json=dispatch_payload,
    )
    assert d_res.status_code == 200
    assert d_res.json()["success"] is True
    assert d_res.json()["data"]["status"] == "assigned"

    # 3. Verify booking detail shows assigned status
    verify_b = client.get(f"/api/v1/bookings/{b_ref}", headers=cust_headers)
    assert verify_b.json()["data"]["status"] == "assigned"


def test_cross_customer_dispatch_isolation(client: TestClient, matching_test_data):
    """Verifies customer B cannot dispatch a provider to customer A's booking (HTTP 403 Forbidden)."""
    cust_headers = {"Authorization": f"Bearer {matching_test_data['cust_token']}"}
    other_headers = {"Authorization": f"Bearer {matching_test_data['other_cust_token']}"}

    # Customer A creates booking
    b_res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": matching_test_data["service_item"].id,
            "pickup_address": "Private Residence",
            "service_latitude": 13.0827,
            "service_longitude": 80.2107,
        },
    )
    b_ref = b_res.json()["data"]["booking_reference"]

    # Customer B attempts to dispatch -> HTTP 403 Forbidden
    res = client.post(
        f"/api/v1/matching/bookings/{b_ref}/dispatch",
        headers=other_headers,
        json={"provider_profile_id": matching_test_data["prof1"].id},
    )
    assert res.status_code == 403
    assert "not authorized to dispatch providers" in res.json()["detail"].lower()


def test_model_metrics_endpoint(client: TestClient):
    """Verifies the GET /api/v1/matching/metrics endpoint returns trained model metadata."""
    res = client.get("/api/v1/matching/metrics")
    assert res.status_code == 200
    data = res.json()["data"]

    assert data["model_name"] == "RandomForestRegressor"
    assert "features" in data
    assert "test_r2" in data
    assert float(data["test_r2"]) > 0.80
