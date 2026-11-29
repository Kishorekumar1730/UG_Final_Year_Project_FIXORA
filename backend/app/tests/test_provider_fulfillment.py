import pytest
from datetime import datetime, timezone
from decimal import Decimal
from fastapi.testclient import TestClient

from app.models.user import User, ProviderProfile, CustomerProfile
from app.models.service import ServiceCategory, ServiceItem
from app.models.booking import Booking, BookingStatusHistory
from app.models.provider import ProviderAssignment
from app.core.security import get_password_hash, create_access_token


@pytest.fixture
def test_data(db_session):
    """Seed prerequisite customers, providers, and services for Module 3 test suite."""
    # 1. Categories and Services
    category = ServiceCategory(
        name="Electrical Services",
        slug="electrical-services",
        description="Home & Industrial electrical repairs",
        display_order=1,
    )
    db_session.add(category)
    db_session.flush()

    service_item = ServiceItem(
        category_id=category.id,
        name="16A Modular Power Socket Repair",
        slug="power-socket-repair",
        description="Fix sparking wall sockets and tripping breakers",
        base_price=Decimal("450.00"),
        estimated_duration_minutes=45,
        is_active=True,
    )
    db_session.add(service_item)

    # 2. Customer
    customer = User(
        email="customer.module3@fixora.com",
        phone_number="+919840199991",
        hashed_password=get_password_hash("Pass123!"),
        full_name="Rajesh Customer",
        role="customer",
        is_active=True,
    )
    db_session.add(customer)
    db_session.flush()

    cust_profile = CustomerProfile(user_id=customer.id, default_address="Sector 48, Chennai")
    db_session.add(cust_profile)

    # 3. Provider 1 (Primary)
    provider1 = User(
        email="arun.varma@fixora.com",
        phone_number="+919876543210",
        hashed_password=get_password_hash("ExpertPass123!"),
        full_name="Arun Varma",
        role="service_provider",
        is_active=True,
    )
    db_session.add(provider1)
    db_session.flush()

    prov1_profile = ProviderProfile(
        user_id=provider1.id,
        business_name="Varma Electricals",
        trade_license_number="LIC-EL-1029",
        id_proof_type="aadhaar",
        experience_years=8.0,
        operating_city="Chennai",
        service_radius_km=15.0,
        current_latitude=13.0827,
        current_longitude=80.2107,
        is_online=True,
        verification_status="verified",
        average_rating=4.9,
        completed_jobs_count=12,
    )
    db_session.add(prov1_profile)

    # 4. Provider 2 (Secondary for conflict testing)
    provider2 = User(
        email="suresh.tech@fixora.com",
        phone_number="+919876543211",
        hashed_password=get_password_hash("ExpertPass123!"),
        full_name="Suresh Tech",
        role="service_provider",
        is_active=True,
    )
    db_session.add(provider2)
    db_session.flush()

    prov2_profile = ProviderProfile(
        user_id=provider2.id,
        business_name="Suresh Fast Fix",
        trade_license_number="LIC-EL-2045",
        id_proof_type="pan",
        experience_years=5.0,
        operating_city="Chennai",
        service_radius_km=10.0,
        current_latitude=13.0900,
        current_longitude=80.2200,
        is_online=True,
        verification_status="verified",
        average_rating=4.7,
        completed_jobs_count=6,
    )
    db_session.add(prov2_profile)

    db_session.commit()

    # Generate Auth Tokens
    cust_token = create_access_token(subject=str(customer.id), role="customer")
    prov1_token = create_access_token(subject=str(provider1.id), role="service_provider")
    prov2_token = create_access_token(subject=str(provider2.id), role="service_provider")

    return {
        "customer": customer,
        "cust_token": cust_token,
        "provider1": provider1,
        "prov1_token": prov1_token,
        "prov1_profile": prov1_profile,
        "provider2": provider2,
        "prov2_token": prov2_token,
        "prov2_profile": prov2_profile,
        "category": category,
        "service_item": service_item,
    }


def test_customer_role_blocked_from_provider_endpoints(client: TestClient, test_data):
    """Verifies that customers receive HTTP 403 Forbidden on provider operations."""
    headers = {"Authorization": f"Bearer {test_data['cust_token']}"}
    
    # 1. Availability toggle
    res = client.put("/api/v1/provider/availability", headers=headers, json={"is_online": True})
    assert res.status_code == 403
    assert "Service Provider account required" in res.json()["detail"]

    # 2. Service requests
    res = client.get("/api/v1/provider/bookings/requests", headers=headers)
    assert res.status_code == 403

    # 3. Dashboard
    res = client.get("/api/v1/provider/dashboard", headers=headers)
    assert res.status_code == 403


def test_provider_availability_toggle(client: TestClient, test_data):
    """Verifies provider can toggle online/offline state and persist in DB."""
    headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}

    # Toggle to False
    res = client.put("/api/v1/provider/availability", headers=headers, json={"is_online": False})
    assert res.status_code == 200
    assert res.json()["success"] is True
    assert res.json()["data"]["is_online"] is False

    # Toggle to True
    res = client.put("/api/v1/provider/availability", headers=headers, json={"is_online": True})
    assert res.status_code == 200
    assert res.json()["data"]["is_online"] is True


def test_provider_service_area_update(client: TestClient, test_data):
    """Verifies geofence radius, operating locality, and GPS coordinate update."""
    headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}
    payload = {
        "operating_city": "Anna Nagar, Chennai",
        "service_radius_km": 20.0,
        "latitude": 13.0850,
        "longitude": 80.2150,
    }
    res = client.put("/api/v1/provider/service-area", headers=headers, json=payload)
    assert res.status_code == 200
    data = res.json()["data"]
    assert data["operating_city"] == "Anna Nagar, Chennai"
    assert data["service_radius_km"] == 20.0
    assert data["current_latitude"] == 13.0850


def test_stream_available_requests(client: TestClient, test_data):
    """Verifies provider can view incoming unassigned booking requests with distance computation."""
    # 1. Customer creates a booking
    cust_headers = {"Authorization": f"Bearer {test_data['cust_token']}"}
    booking_payload = {
        "service_item_id": test_data["service_item"].id,
        "booking_type": "instant",
        "pickup_address": "Door 18, 5th Main Road, Anna Nagar West, Chennai",
        "service_latitude": 13.0885,
        "service_longitude": 80.2140,
        "problem_description": "Wall socket sparking under load",
        "estimated_price": 500.0,
    }
    res = client.post("/api/v1/bookings/", headers=cust_headers, json=booking_payload)
    assert res.status_code == 201
    booking_ref = res.json()["data"]["booking_reference"]

    # 2. Provider queries available requests
    prov_headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}
    res = client.get("/api/v1/provider/bookings/requests", headers=prov_headers)
    assert res.status_code == 200
    jobs = res.json()["data"]
    assert len(jobs) >= 1
    target_job = next((j for j in jobs if j["booking_reference"] == booking_ref), None)
    assert target_job is not None
    assert target_job["customer_name"] == "Rajesh Customer"
    assert target_job["service_name"] == "16A Modular Power Socket Repair"
    assert target_job["distance_km"] > 0.0


def test_atomic_job_acceptance_and_conflict(client: TestClient, test_data):
    """Verifies atomic job acceptance and prevents race condition / double-accept with HTTP 409."""
    # 1. Create booking
    cust_headers = {"Authorization": f"Bearer {test_data['cust_token']}"}
    res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": test_data["service_item"].id,
            "pickup_address": "Plot 4B Metro Area",
            "service_latitude": 13.0885,
            "service_longitude": 80.2140,
        },
    )
    booking_ref = res.json()["data"]["booking_reference"]

    # 2. Provider 1 accepts the job
    prov1_headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}
    res = client.post(f"/api/v1/provider/bookings/{booking_ref}/accept", headers=prov1_headers)
    assert res.status_code == 200
    assert res.json()["success"] is True
    assert res.json()["data"]["status"] == "accepted"

    # 3. Provider 2 attempts to accept the same job -> Must fail with 409 Conflict
    prov2_headers = {"Authorization": f"Bearer {test_data['prov2_token']}"}
    res = client.post(f"/api/v1/provider/bookings/{booking_ref}/accept", headers=prov2_headers)
    assert res.status_code == 409
    assert "no longer available" in res.json()["detail"].lower() or "already been accepted" in res.json()["detail"].lower()


def test_provider_decline_workflow(client: TestClient, test_data):
    """Verifies provider can decline a job; job is excluded for them but remains available for other providers."""
    # 1. Create booking
    cust_headers = {"Authorization": f"Bearer {test_data['cust_token']}"}
    res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": test_data["service_item"].id,
            "pickup_address": "Sector 49 Anna Nagar",
            "service_latitude": 13.0900,
            "service_longitude": 80.2200,
        },
    )
    booking_ref = res.json()["data"]["booking_reference"]

    # 2. Provider 1 declines the job
    prov1_headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}
    res = client.post(
        f"/api/v1/provider/bookings/{booking_ref}/decline",
        headers=prov1_headers,
        json={"reason": "Currently handling an emergency repair"},
    )
    assert res.status_code == 200
    assert res.json()["success"] is True

    # 3. Provider 1 should no longer see it in available list
    res = client.get("/api/v1/provider/bookings/requests", headers=prov1_headers)
    p1_jobs = [j["booking_reference"] for j in res.json()["data"]]
    assert booking_ref not in p1_jobs

    # 4. Provider 2 SHOULD still see it in their available list
    prov2_headers = {"Authorization": f"Bearer {test_data['prov2_token']}"}
    res = client.get("/api/v1/provider/bookings/requests", headers=prov2_headers)
    p2_jobs = [j["booking_reference"] for j in res.json()["data"]]
    assert booking_ref in p2_jobs


def test_sequential_status_transitions_and_validation(client: TestClient, test_data):
    """Verifies strict sequential status transitions: accepted -> on_the_way -> arrived -> in_progress -> completed."""
    # 1. Create and accept booking
    cust_headers = {"Authorization": f"Bearer {test_data['cust_token']}"}
    res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": test_data["service_item"].id,
            "pickup_address": "Test Locality",
            "service_latitude": 13.0827,
            "service_longitude": 80.2107,
        },
    )
    booking_ref = res.json()["data"]["booking_reference"]
    prov1_headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}
    client.post(f"/api/v1/provider/bookings/{booking_ref}/accept", headers=prov1_headers)

    # 2. Invalid jump: Try to transition accepted -> completed directly
    res = client.put(
        f"/api/v1/provider/bookings/{booking_ref}/status",
        headers=prov1_headers,
        json={"status": "completed"},
    )
    assert res.status_code == 400
    assert "Invalid status transition" in res.json()["detail"]

    # 3. Valid Step 1: accepted -> on_the_way
    res = client.put(
        f"/api/v1/provider/bookings/{booking_ref}/status",
        headers=prov1_headers,
        json={"status": "on_the_way", "notes": "Technician departing workshop"},
    )
    assert res.status_code == 200
    assert res.json()["data"]["status"] == "on_the_way"

    # 4. Valid Step 2: on_the_way -> arrived
    res = client.put(
        f"/api/v1/provider/bookings/{booking_ref}/status",
        headers=prov1_headers,
        json={"status": "arrived", "notes": "Reached customer doorstep"},
    )
    assert res.status_code == 200
    assert res.json()["data"]["status"] == "arrived"

    # 5. Valid Step 3: arrived -> in_progress
    res = client.put(
        f"/api/v1/provider/bookings/{booking_ref}/status",
        headers=prov1_headers,
        json={"status": "in_progress", "notes": "Diagnostic testing started"},
    )
    assert res.status_code == 200
    assert res.json()["data"]["status"] == "in_progress"

    # 6. Valid Step 4: in_progress -> complete_job endpoint
    res = client.post(
        f"/api/v1/provider/bookings/{booking_ref}/complete",
        headers=prov1_headers,
        json={"final_price": 550.0, "completion_notes": "Replaced modular socket and tested load."},
    )
    assert res.status_code == 200
    data = res.json()["data"]
    assert data["status"] == "completed"
    assert float(data["final_price"]) == 550.0


def test_cross_provider_isolation_on_assigned_booking(client: TestClient, test_data):
    """Verifies Provider 2 cannot view or modify a booking assigned to Provider 1."""
    # 1. Create and Provider 1 accepts
    cust_headers = {"Authorization": f"Bearer {test_data['cust_token']}"}
    res = client.post(
        "/api/v1/bookings/",
        headers=cust_headers,
        json={
            "service_item_id": test_data["service_item"].id,
            "pickup_address": "Private Residence",
            "service_latitude": 13.0827,
            "service_longitude": 80.2107,
        },
    )
    booking_ref = res.json()["data"]["booking_reference"]
    prov1_headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}
    client.post(f"/api/v1/provider/bookings/{booking_ref}/accept", headers=prov1_headers)

    # 2. Provider 2 attempts to get job details -> HTTP 403 Forbidden
    prov2_headers = {"Authorization": f"Bearer {test_data['prov2_token']}"}
    res = client.get(f"/api/v1/provider/bookings/{booking_ref}", headers=prov2_headers)
    assert res.status_code == 403
    assert "assigned to another service provider" in res.json()["detail"].lower()

    # 3. Provider 2 attempts to update status -> HTTP 403 Forbidden
    res = client.put(
        f"/api/v1/provider/bookings/{booking_ref}/status",
        headers=prov2_headers,
        json={"status": "on_the_way"},
    )
    assert res.status_code == 403
    assert "not the assigned service provider" in res.json()["detail"].lower()


def test_provider_dashboard_and_active_bookings(client: TestClient, test_data):
    """Verifies provider dashboard aggregates active jobs, earnings, and metrics accurately."""
    prov1_headers = {"Authorization": f"Bearer {test_data['prov1_token']}"}

    res = client.get("/api/v1/provider/dashboard", headers=prov1_headers)
    assert res.status_code == 200
    data = res.json()["data"]
    assert "today_jobs_count" in data
    assert "active_jobs_count" in data
    assert "today_earnings" in data
    assert "pending_available_count" in data
    assert data["is_online"] is True
