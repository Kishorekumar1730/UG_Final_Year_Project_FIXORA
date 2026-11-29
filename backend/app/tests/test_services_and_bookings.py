from decimal import Decimal
from datetime import datetime, timedelta, timezone
import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.models.service import ServiceCategory, ServiceItem
from app.models.booking import Booking, BookingStatusHistory
from app.models.user import User


@pytest.fixture
def seed_test_catalogue(db_session: Session):
    """Seeds test database with standard service categories and items."""
    cat1 = ServiceCategory(
        slug="vehicle-breakdown",
        name="Vehicle Breakdown & Roadside Assistance",
        description="Emergency automobile mechanics and roadside services.",
        display_order=1,
        is_active=True,
    )
    cat2 = ServiceCategory(
        slug="electrical-services",
        name="Electrical & Wiring Services",
        description="Certified residential electrical repair.",
        display_order=2,
        is_active=True,
    )
    db_session.add_all([cat1, cat2])
    db_session.flush()

    item1 = ServiceItem(
        category_id=cat1.id,
        slug="car-puncture-repair",
        name="Car Tyre Puncture / Spare Swap",
        description="On-site tubeless tyre puncture repair.",
        base_price=Decimal("250.00"),
        estimated_duration_minutes=30,
        is_emergency_supported=True,
        is_active=True,
    )
    item2 = ServiceItem(
        category_id=cat1.id,
        slug="battery-jumpstart",
        name="Battery Jumpstart & Voltage Check",
        description="Heavy-duty jumpstart cables and battery alternator test.",
        base_price=Decimal("350.00"),
        estimated_duration_minutes=25,
        is_emergency_supported=True,
        is_active=True,
    )
    item3 = ServiceItem(
        category_id=cat2.id,
        slug="ceiling-fan-repair",
        name="Ceiling Fan Repair & Capacitor Swap",
        description="Winding inspection, bearing lubrication, and capacitor replacement.",
        base_price=Decimal("200.00"),
        estimated_duration_minutes=35,
        is_emergency_supported=False,
        is_active=True,
    )
    db_session.add_all([item1, item2, item3])
    db_session.commit()
    return {"cat1": cat1, "cat2": cat2, "item1": item1, "item2": item2, "item3": item3}


@pytest.fixture
def registered_customer_token(client: TestClient) -> str:
    """Registers a customer and returns their JWT access token."""
    resp = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "booking.tester@example.com",
            "phone_number": "+919876500001",
            "password": "Password123!",
            "full_name": "Booking Tester",
            "default_address": "100 Anna Salai, Chennai",
        },
    )
    assert resp.status_code == 201
    return resp.json()["data"]["access_token"]


@pytest.fixture
def second_customer_token(client: TestClient) -> str:
    """Registers a second customer for ownership tests."""
    resp = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "second.tester@example.com",
            "phone_number": "+919876500002",
            "password": "Password123!",
            "full_name": "Second Tester",
        },
    )
    assert resp.status_code == 201
    return resp.json()["data"]["access_token"]


@pytest.fixture
def registered_provider_token(client: TestClient) -> str:
    """Registers a service provider and returns their JWT token."""
    resp = client.post(
        "/api/v1/auth/provider/register",
        json={
            "email": "provider.tester@example.com",
            "phone_number": "+919876500003",
            "password": "Password123!",
            "full_name": "Provider Tester",
            "business_name": "Test Garage",
        },
    )
    assert resp.status_code == 201
    return resp.json()["data"]["access_token"]


def test_list_service_categories(client: TestClient, seed_test_catalogue):
    """Verify listing all active categories returns nested service items."""
    resp = client.get("/api/v1/services/categories")
    assert resp.status_code == 200
    data = resp.json()
    assert data["success"] is True
    assert len(data["data"]) >= 2
    slugs = [c["slug"] for c in data["data"]]
    assert "vehicle-breakdown" in slugs
    assert "electrical-services" in slugs

    # Check nested items
    vehicle_cat = next(c for c in data["data"] if c["slug"] == "vehicle-breakdown")
    assert len(vehicle_cat["items"]) == 2


def test_get_category_by_slug_and_id(client: TestClient, seed_test_catalogue):
    """Verify single category retrieval by slug and by integer ID."""
    # By slug
    resp_slug = client.get("/api/v1/services/categories/vehicle-breakdown")
    assert resp_slug.status_code == 200
    assert resp_slug.json()["data"]["name"] == "Vehicle Breakdown & Roadside Assistance"

    # By ID
    cat_id = seed_test_catalogue["cat1"].id
    resp_id = client.get(f"/api/v1/services/categories/{cat_id}")
    assert resp_id.status_code == 200
    assert resp_id.json()["data"]["slug"] == "vehicle-breakdown"

    # Non-existent
    resp_404 = client.get("/api/v1/services/categories/nonexistent-slug")
    assert resp_404.status_code == 404


def test_search_and_filter_services(client: TestClient, seed_test_catalogue):
    """Verify keyword searching and emergency filtering across catalogue items."""
    # Keyword search for "puncture"
    resp_search = client.get("/api/v1/services/items?search=puncture")
    assert resp_search.status_code == 200
    items = resp_search.json()["data"]
    assert len(items) == 1
    assert items[0]["slug"] == "car-puncture-repair"

    # Filter by category_slug
    resp_cat = client.get("/api/v1/services/items?category_slug=electrical-services")
    assert resp_cat.status_code == 200
    assert len(resp_cat.json()["data"]) == 1
    assert resp_cat.json()["data"][0]["slug"] == "ceiling-fan-repair"

    # Filter by emergency supported
    resp_emerg = client.get("/api/v1/services/items?is_emergency=true")
    assert resp_emerg.status_code == 200
    assert all(i["is_emergency_supported"] is True for i in resp_emerg.json()["data"])


def test_get_service_item_detail(client: TestClient, seed_test_catalogue):
    """Verify detailed service item endpoint returns pricing and category context."""
    resp = client.get("/api/v1/services/items/battery-jumpstart")
    assert resp.status_code == 200
    item = resp.json()["data"]
    assert item["slug"] == "battery-jumpstart"
    assert float(item["base_price"]) == 350.00
    assert item["category_name"] == "Vehicle Breakdown & Roadside Assistance"
    assert item["category_slug"] == "vehicle-breakdown"

    # Non-existent item
    resp_404 = client.get("/api/v1/services/items/non-existent-item")
    assert resp_404.status_code == 404


def test_unauthenticated_booking_rejected(client: TestClient, seed_test_catalogue):
    """Verify booking creation without authentication returns 401 Unauthorized."""
    payload = {
        "service_slug": "car-puncture-repair",
        "pickup_address": "12 GST Road, Chennai",
        "service_latitude": 13.0827,
        "service_longitude": 80.2707,
    }
    resp = client.post("/api/v1/bookings", json=payload)
    assert resp.status_code == 401


def test_provider_role_blocked_from_booking(client: TestClient, seed_test_catalogue, registered_provider_token):
    """Verify service providers cannot initiate customer bookings (HTTP 403)."""
    headers = {"Authorization": f"Bearer {registered_provider_token}"}
    payload = {
        "service_slug": "car-puncture-repair",
        "pickup_address": "12 GST Road, Chennai",
        "service_latitude": 13.0827,
        "service_longitude": 80.2707,
    }
    resp = client.post("/api/v1/bookings", json=payload, headers=headers)
    assert resp.status_code == 403
    assert "Customer account required" in resp.json()["detail"]


def test_create_instant_booking_success(client: TestClient, seed_test_catalogue, registered_customer_token, db_session: Session):
    """Verify customer can create an instant booking, generating reference and audit trail."""
    headers = {"Authorization": f"Bearer {registered_customer_token}"}
    payload = {
        "service_slug": "car-puncture-repair",
        "booking_type": "instant",
        "pickup_address": "25 Anna Nagar Main Road, Chennai",
        "service_latitude": 13.0850,
        "service_longitude": 80.2100,
        "problem_description": "Rear left tyre is completely flat with a visible nail.",
    }
    resp = client.post("/api/v1/bookings", json=payload, headers=headers)
    assert resp.status_code == 201
    data = resp.json()["data"]
    assert data["booking_reference"].startswith("FXR-BK-")
    assert data["status"] == "requested"
    assert data["pickup_address"] == "25 Anna Nagar Main Road, Chennai"
    assert float(data["estimated_price"]) == 250.00
    assert data["service_item"]["name"] == "Car Tyre Puncture / Spare Swap"
    assert len(data["status_history"]) == 1
    assert data["status_history"][0]["to_status"] == "requested"

    # Verify database persistence
    booking_in_db = db_session.query(Booking).filter(Booking.booking_reference == data["booking_reference"]).first()
    assert booking_in_db is not None
    assert booking_in_db.status == "requested"
    assert len(booking_in_db.status_history) == 1


def test_create_scheduled_booking(client: TestClient, seed_test_catalogue, registered_customer_token):
    """Verify customer can create a scheduled booking with a valid future timestamp."""
    headers = {"Authorization": f"Bearer {registered_customer_token}"}
    future_time = (datetime.now(timezone.utc) + timedelta(days=2)).isoformat()
    payload = {
        "service_slug": "battery-jumpstart",
        "booking_type": "scheduled",
        "scheduled_time": future_time,
        "pickup_address": "50 OMR IT Expressway, Chennai",
        "service_latitude": 12.9800,
        "service_longitude": 80.2500,
    }
    resp = client.post("/api/v1/bookings", json=payload, headers=headers)
    assert resp.status_code == 201
    assert resp.json()["data"]["booking_type"] == "scheduled"


def test_scheduled_booking_with_past_time_rejected(client: TestClient, seed_test_catalogue, registered_customer_token):
    """Verify scheduling appointment in the past is rejected with 400 Bad Request."""
    headers = {"Authorization": f"Bearer {registered_customer_token}"}
    past_time = (datetime.now(timezone.utc) - timedelta(days=1)).isoformat()
    payload = {
        "service_slug": "battery-jumpstart",
        "booking_type": "scheduled",
        "scheduled_time": past_time,
        "pickup_address": "50 OMR IT Expressway, Chennai",
        "service_latitude": 12.9800,
        "service_longitude": 80.2500,
    }
    resp = client.post("/api/v1/bookings", json=payload, headers=headers)
    assert resp.status_code == 400
    assert "cannot be in the past" in resp.json()["detail"]


def test_customer_booking_history(client: TestClient, seed_test_catalogue, registered_customer_token):
    """Verify customer can view their personal booking history."""
    headers = {"Authorization": f"Bearer {registered_customer_token}"}

    # Place two bookings
    client.post(
        "/api/v1/bookings",
        json={
            "service_slug": "car-puncture-repair",
            "pickup_address": "Address 1",
            "service_latitude": 13.0,
            "service_longitude": 80.0,
        },
        headers=headers,
    )
    client.post(
        "/api/v1/bookings",
        json={
            "service_slug": "battery-jumpstart",
            "pickup_address": "Address 2",
            "service_latitude": 13.0,
            "service_longitude": 80.0,
        },
        headers=headers,
    )

    resp = client.get("/api/v1/bookings", headers=headers)
    assert resp.status_code == 200
    bookings = resp.json()["data"]
    assert len(bookings) >= 2


def test_booking_ownership_and_cross_customer_isolation(client: TestClient, seed_test_catalogue, registered_customer_token, second_customer_token):
    """Verify Customer B cannot access Customer A's booking (HTTP 403)."""
    headers_a = {"Authorization": f"Bearer {registered_customer_token}"}
    headers_b = {"Authorization": f"Bearer {second_customer_token}"}

    # Customer A creates booking
    create_resp = client.post(
        "/api/v1/bookings",
        json={
            "service_slug": "car-puncture-repair",
            "pickup_address": "Customer A Private Address",
            "service_latitude": 13.05,
            "service_longitude": 80.22,
        },
        headers=headers_a,
    )
    booking_id = create_resp.json()["data"]["id"]

    # Customer A can retrieve their own booking
    get_a = client.get(f"/api/v1/bookings/{booking_id}", headers=headers_a)
    assert get_a.status_code == 200

    # Customer B attempts to retrieve Customer A's booking -> 403 Forbidden
    get_b = client.get(f"/api/v1/bookings/{booking_id}", headers=headers_b)
    assert get_b.status_code == 403
    assert "not authorized" in get_b.json()["detail"]


def test_cancel_booking_workflow(client: TestClient, seed_test_catalogue, registered_customer_token):
    """Verify customer can cancel a pending booking with status audit history."""
    headers = {"Authorization": f"Bearer {registered_customer_token}"}

    create_resp = client.post(
        "/api/v1/bookings",
        json={
            "service_slug": "car-puncture-repair",
            "pickup_address": "Cancel Address",
            "service_latitude": 13.05,
            "service_longitude": 80.22,
        },
        headers=headers,
    )
    booking_id = create_resp.json()["data"]["id"]

    # Cancel booking
    cancel_resp = client.post(
        f"/api/v1/bookings/{booking_id}/cancel",
        json={"reason": "Found spare tyre in boot."},
        headers=headers,
    )
    assert cancel_resp.status_code == 200
    cancelled_data = cancel_resp.json()["data"]
    assert cancelled_data["status"] == "cancelled"
    assert len(cancelled_data["status_history"]) == 2
    assert cancelled_data["status_history"][1]["to_status"] == "cancelled"

    # Attempting to cancel again returns 400
    cancel_again = client.post(
        f"/api/v1/bookings/{booking_id}/cancel",
        json={"reason": "Already cancelled."},
        headers=headers,
    )
    assert cancel_again.status_code == 400
