import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.models.user import User, CustomerProfile, ProviderProfile
from app.core.security import create_access_token


def test_customer_registration_success(client: TestClient, db_session: Session):
    """Verify customer registration provisions User and CustomerProfile and returns JWT."""
    payload = {
        "email": "priya.sharma@example.com",
        "phone_number": "+919876543210",
        "password": "StrongPassword123!",
        "full_name": "Priya Sharma",
        "preferred_language": "ta",
        "default_address": "12 Anna Salai, Chennai, TN",
        "latitude": 13.0827,
        "longitude": 80.2707,
        "emergency_contact": "+919876543299",
    }
    response = client.post("/api/v1/auth/customer/register", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["success"] is True
    assert "access_token" in data["data"]
    assert data["data"]["role"] == "customer"
    assert data["data"]["email"] == "priya.sharma@example.com"
    assert data["data"]["full_name"] == "Priya Sharma"

    # Verify database persistence
    user = db_session.query(User).filter(User.email == "priya.sharma@example.com").first()
    assert user is not None
    assert user.role == "customer"
    assert user.customer_profile is not None
    assert user.customer_profile.preferred_language == "ta"
    assert user.customer_profile.latitude == 13.0827


def test_customer_login_success(client: TestClient):
    """Verify customer can authenticate via email or phone number."""
    # Register customer
    reg_payload = {
        "email": "karthik.rajan@example.com",
        "phone_number": "+919123456789",
        "password": "SecurePassword999!",
        "full_name": "Karthik Rajan",
    }
    client.post("/api/v1/auth/customer/register", json=reg_payload)

    # Login via email
    login_email = client.post(
        "/api/v1/auth/customer/login",
        json={"username": "karthik.rajan@example.com", "password": "SecurePassword999!"},
    )
    assert login_email.status_code == 200
    assert login_email.json()["data"]["email"] == "karthik.rajan@example.com"

    # Login via phone
    login_phone = client.post(
        "/api/v1/auth/customer/login",
        json={"username": "+919123456789", "password": "SecurePassword999!"},
    )
    assert login_phone.status_code == 200
    assert login_phone.json()["data"]["email"] == "karthik.rajan@example.com"


def test_provider_registration_success(client: TestClient, db_session: Session):
    """Verify service provider onboarding provisions User and ProviderProfile."""
    payload = {
        "email": "murugan.mechanic@example.com",
        "phone_number": "+919988776655",
        "password": "MechanicPass2026!",
        "full_name": "Murugan S",
        "business_name": "Murugan Auto Care",
        "trade_license_number": "TN-CHN-MEC-8842",
        "id_proof_type": "aadhaar",
        "experience_years": 8.5,
        "operating_city": "Chennai",
        "service_radius_km": 20.0,
        "current_latitude": 13.0500,
        "current_longitude": 80.2100,
    }
    response = client.post("/api/v1/auth/provider/register", json=payload)
    assert response.status_code == 201
    data = response.json()
    assert data["success"] is True
    assert data["data"]["role"] == "service_provider"

    # Verify database persistence
    user = db_session.query(User).filter(User.email == "murugan.mechanic@example.com").first()
    assert user is not None
    assert user.role == "service_provider"
    assert user.provider_profile is not None
    assert user.provider_profile.business_name == "Murugan Auto Care"
    assert user.provider_profile.experience_years == 8.5
    assert user.provider_profile.verification_status == "pending"


def test_provider_login_success(client: TestClient):
    """Verify service provider can authenticate through provider login endpoint."""
    reg_payload = {
        "email": "anitha.plumbing@example.com",
        "phone_number": "+919443322110",
        "password": "PlumberPass456!",
        "full_name": "Anitha V",
        "business_name": "Anitha Plumbing Works",
    }
    client.post("/api/v1/auth/provider/register", json=reg_payload)

    login_resp = client.post(
        "/api/v1/auth/provider/login",
        json={"username": "anitha.plumbing@example.com", "password": "PlumberPass456!"},
    )
    assert login_resp.status_code == 200
    assert login_resp.json()["data"]["role"] == "service_provider"


def test_cross_role_login_rejection(client: TestClient):
    """Verify customer cannot log into provider portal and vice versa."""
    # 1. Register customer
    client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "cust.test@example.com",
            "phone_number": "+918888811111",
            "password": "Password123!",
            "full_name": "Customer Test",
        },
    )

    # 2. Register provider
    client.post(
        "/api/v1/auth/provider/register",
        json={
            "email": "prov.test@example.com",
            "phone_number": "+918888822222",
            "password": "Password123!",
            "full_name": "Provider Test",
        },
    )

    # Customer attempts provider login -> 403 Forbidden
    cust_to_prov = client.post(
        "/api/v1/auth/provider/login",
        json={"username": "cust.test@example.com", "password": "Password123!"},
    )
    assert cust_to_prov.status_code == 403
    assert "cannot log in via the 'service_provider' portal" in cust_to_prov.json()["detail"]

    # Provider attempts customer login -> 403 Forbidden
    prov_to_cust = client.post(
        "/api/v1/auth/customer/login",
        json={"username": "prov.test@example.com", "password": "Password123!"},
    )
    assert prov_to_cust.status_code == 403
    assert "cannot log in via the 'customer' portal" in prov_to_cust.json()["detail"]


def test_duplicate_email_and_phone_rejection(client: TestClient):
    """Verify duplicate email and phone registrations are rejected with 409 Conflict."""
    payload = {
        "email": "duplicate.user@example.com",
        "phone_number": "+917777700000",
        "password": "Password123!",
        "full_name": "Original User",
    }
    client.post("/api/v1/auth/customer/register", json=payload)

    # Duplicate email
    dup_email = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "duplicate.user@example.com",
            "phone_number": "+917777700001",
            "password": "Password123!",
            "full_name": "Different Name",
        },
    )
    assert dup_email.status_code == 409
    assert "already exists" in dup_email.json()["detail"]

    # Duplicate phone
    dup_phone = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "different.email@example.com",
            "phone_number": "+917777700000",
            "password": "Password123!",
            "full_name": "Different Name",
        },
    )
    assert dup_phone.status_code == 409
    assert "already exists" in dup_phone.json()["detail"]


def test_invalid_credentials_rejected(client: TestClient):
    """Verify incorrect credentials return 401 Unauthorized."""
    resp = client.post(
        "/api/v1/auth/customer/login",
        json={"username": "nonexistent@example.com", "password": "WrongPassword"},
    )
    assert resp.status_code == 401
    assert "Incorrect email/phone number or password" in resp.json()["detail"]


def test_protected_me_endpoint_and_token_validation(client: TestClient):
    """Verify /auth/me returns current user profile when authenticated and 401 when missing."""
    # 1. Unauthenticated -> 401
    unauth = client.get("/api/v1/auth/me")
    assert unauth.status_code == 401

    # 2. Authenticated customer
    reg = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "me.customer@example.com",
            "phone_number": "+916666611111",
            "password": "Password123!",
            "full_name": "Me Customer",
        },
    )
    token = reg.json()["data"]["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    me_resp = client.get("/api/v1/auth/me", headers=headers)
    assert me_resp.status_code == 200
    user_data = me_resp.json()["data"]
    assert user_data["email"] == "me.customer@example.com"
    assert user_data["role"] == "customer"
    assert user_data["customer_profile"] is not None


def test_rbac_profile_endpoint_isolation(client: TestClient):
    """Verify RBAC role checks: customers cannot access provider endpoints and vice versa."""
    # Customer
    cust_reg = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "rbac.cust@example.com",
            "phone_number": "+915555511111",
            "password": "Password123!",
            "full_name": "RBAC Customer",
        },
    )
    cust_token = cust_reg.json()["data"]["access_token"]
    cust_headers = {"Authorization": f"Bearer {cust_token}"}

    # Provider
    prov_reg = client.post(
        "/api/v1/auth/provider/register",
        json={
            "email": "rbac.prov@example.com",
            "phone_number": "+915555522222",
            "password": "Password123!",
            "full_name": "RBAC Provider",
            "business_name": "RBAC Services",
        },
    )
    prov_token = prov_reg.json()["data"]["access_token"]
    prov_headers = {"Authorization": f"Bearer {prov_token}"}

    # Customer accesses customer profile -> 200 OK
    cust_ok = client.get("/api/v1/users/customer/profile", headers=cust_headers)
    assert cust_ok.status_code == 200

    # Customer accesses provider profile -> 403 Forbidden
    cust_forbidden = client.get("/api/v1/users/provider/profile", headers=cust_headers)
    assert cust_forbidden.status_code == 403
    assert "Service Provider account required" in cust_forbidden.json()["detail"]

    # Provider accesses provider profile -> 200 OK
    prov_ok = client.get("/api/v1/users/provider/profile", headers=prov_headers)
    assert prov_ok.status_code == 200
    assert prov_ok.json()["data"]["business_name"] == "RBAC Services"

    # Provider accesses customer profile -> 403 Forbidden
    prov_forbidden = client.get("/api/v1/users/customer/profile", headers=prov_headers)
    assert prov_forbidden.status_code == 403
    assert "Customer account required" in prov_forbidden.json()["detail"]


def test_customer_profile_update(client: TestClient):
    """Verify customer profile can be updated via PUT /users/customer/profile."""
    reg = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "update.cust@example.com",
            "phone_number": "+914444411111",
            "password": "Password123!",
            "full_name": "Before Update",
        },
    )
    token = reg.json()["data"]["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    update_payload = {
        "full_name": "After Update",
        "preferred_language": "ta",
        "default_address": "45 New Beach Road, Chennai",
        "latitude": 12.9800,
        "longitude": 80.2600,
    }
    put_resp = client.put("/api/v1/users/customer/profile", json=update_payload, headers=headers)
    assert put_resp.status_code == 200
    updated_data = put_resp.json()["data"]
    assert updated_data["full_name"] == "After Update"
    assert updated_data["customer_profile"]["default_address"] == "45 New Beach Road, Chennai"
    assert updated_data["customer_profile"]["latitude"] == 12.9800


def test_provider_profile_update(client: TestClient):
    """Verify provider profile can toggle online status and modify operational details."""
    reg = client.post(
        "/api/v1/auth/provider/register",
        json={
            "email": "update.prov@example.com",
            "phone_number": "+913333311111",
            "password": "Password123!",
            "full_name": "Provider Tech",
            "business_name": "Original Garage",
        },
    )
    token = reg.json()["data"]["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    update_payload = {
        "business_name": "Upgraded Garage 24x7",
        "service_radius_km": 30.0,
        "is_online": True,
        "current_latitude": 13.0123,
        "current_longitude": 80.2012,
    }
    put_resp = client.put("/api/v1/users/provider/profile", json=update_payload, headers=headers)
    assert put_resp.status_code == 200
    updated_data = put_resp.json()["data"]
    assert updated_data["provider_profile"]["business_name"] == "Upgraded Garage 24x7"
    assert updated_data["provider_profile"]["service_radius_km"] == 30.0
    assert updated_data["provider_profile"]["is_online"] is True
