"""
FIXORA Phase-1 Comprehensive Functional, Validation, Security, AI/ML & E2E Integration Tests.
Covers Stage 3 (Module 1), Stage 4 (Module 2), Stage 5 (Module 3), Stage 6 (Module 4),
Stage 7 (Database Integrity), and Stage 9 (End-to-End Integration).
"""
from datetime import datetime, timedelta, timezone
from decimal import Decimal
import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.core.security import create_access_token, get_password_hash
from app.models.booking import Booking
from app.models.matching import MatchingResult
from app.models.provider import ProviderAssignment, ProviderCapability
from app.models.service import ServiceCategory, ServiceItem
from app.models.user import CustomerProfile, ProviderProfile, User
from app.services.matching_service import MatchingEngineService


@pytest.fixture
def phase1_env(db_session: Session):
    """Creates rich realistic Phase-1 dummy actors, categories, and capabilities."""
    veh_cat = ServiceCategory(
        name="Vehicle Breakdown & Roadside Assistance",
        slug="vehicle-breakdown",
        description="Roadside mechanics",
        display_order=1,
    )
    elec_cat = ServiceCategory(
        name="Electrical & Wiring Services",
        slug="electrical-services",
        description="Residential electrical",
        display_order=2,
    )
    plumb_cat = ServiceCategory(
        name="Plumbing & Water Systems",
        slug="plumbing-services",
        description="Plumbing repairs",
        display_order=3,
    )
    db_session.add_all([veh_cat, elec_cat, plumb_cat])
    db_session.flush()

    svc_puncture = ServiceItem(
        category_id=veh_cat.id,
        name="Car Tyre Puncture / Spare Swap",
        slug="car-puncture-repair",
        description="Puncture repair",
        base_price=Decimal("250.00"),
        estimated_duration_minutes=30,
        is_emergency_supported=True,
    )
    svc_breakdown = ServiceItem(
        category_id=veh_cat.id,
        name="Car Breakdown Assistance",
        slug="car-breakdown-assistance",
        description="Emergency towing & engine triage",
        base_price=Decimal("550.00"),
        estimated_duration_minutes=45,
        is_emergency_supported=True,
    )
    svc_electrical = ServiceItem(
        category_id=elec_cat.id,
        name="Electrical Repair & Wiring Check",
        slug="electrical-repair",
        description="Wiring and switchgear",
        base_price=Decimal("280.00"),
        estimated_duration_minutes=40,
        is_emergency_supported=True,
    )
    svc_plumbing = ServiceItem(
        category_id=plumb_cat.id,
        name="Emergency Pipe Burst / Leakage Fix",
        slug="pipe-leakage-fix",
        description="Pipe leak repair",
        base_price=Decimal("280.00"),
        estimated_duration_minutes=45,
        is_emergency_supported=True,
    )
    db_session.add_all([svc_puncture, svc_breakdown, svc_electrical, svc_plumbing])
    db_session.flush()

    def make_customer(email, phone, name):
        u = User(
            email=email,
            phone_number=phone,
            hashed_password=get_password_hash("CustomerPass123!"),
            full_name=name,
            role="customer",
            is_active=True,
            is_verified=True,
        )
        db_session.add(u)
        db_session.flush()
        p = CustomerProfile(user_id=u.id, default_address="Anna Nagar, Chennai")
        db_session.add(p)
        db_session.flush()
        return u

    def make_provider(
        email,
        phone,
        name,
        biz,
        lat,
        lon,
        radius=15.0,
        is_online=True,
        ver_status="verified",
        rating=4.8,
        exp=5.0,
        jobs=20,
        skills=None,
        tier="standard",
    ):
        u = User(
            email=email,
            phone_number=phone,
            hashed_password=get_password_hash("ProviderPass123!"),
            full_name=name,
            role="service_provider",
            is_active=True,
            is_verified=(ver_status == "verified"),
        )
        db_session.add(u)
        db_session.flush()
        prof = ProviderProfile(
            user_id=u.id,
            business_name=biz,
            trade_license_number=f"LIC-{u.id}",
            experience_years=exp,
            operating_city="Chennai",
            service_radius_km=radius,
            current_latitude=lat,
            current_longitude=lon,
            is_online=is_online,
            verification_status=ver_status,
            average_rating=rating,
            completed_jobs_count=jobs,
        )
        db_session.add(prof)
        db_session.flush()
        for item, t in (skills or []):
            db_session.add(
                ProviderCapability(
                    provider_profile_id=prof.id,
                    service_item_id=item.id,
                    experience_tier=t,
                    is_certified=True,
                )
            )
        db_session.flush()
        return u, prof

    cust1 = make_customer("cust1@example.test", "+919111100001", "Customer One")
    cust2 = make_customer("cust2@example.test", "+919111100002", "Customer Two")

    # Provider A: Online, verified, close (Anna Nagar), Vehicle Mechanic (exact puncture + breakdown)
    prov_a_user, prov_a = make_provider(
        "prova@example.test",
        "+919222200001",
        "Mechanic A",
        "A1 Auto Works",
        13.0850,
        80.2110,
        radius=15.0,
        is_online=True,
        ver_status="verified",
        rating=4.92,
        exp=7.0,
        jobs=40,
        skills=[(svc_puncture, "master"), (svc_breakdown, "master")],
    )
    # Provider B: Online, verified, slightly farther (T Nagar), Vehicle Mechanic (exact puncture)
    prov_b_user, prov_b = make_provider(
        "provb@example.test",
        "+919222200002",
        "Mechanic B",
        "B2 Roadside",
        13.0418,
        80.2341,
        radius=12.0,
        is_online=True,
        ver_status="verified",
        rating=4.35,
        exp=3.0,
        jobs=12,
        skills=[(svc_puncture, "standard")],
    )
    # Provider C: Online, verified, Electrical Tech ONLY (cross-category test)
    prov_c_user, prov_c = make_provider(
        "provc@example.test",
        "+919222200003",
        "Electrician C",
        "Spark Electricals",
        13.0840,
        80.2100,
        radius=15.0,
        is_online=True,
        ver_status="verified",
        rating=4.95,
        exp=8.0,
        jobs=60,
        skills=[(svc_electrical, "master")],
    )
    # Provider D: Offline Vehicle Mechanic
    prov_d_user, prov_d = make_provider(
        "provd@example.test",
        "+919222200004",
        "Offline Mechanic D",
        "Offline Auto",
        13.0830,
        80.2108,
        radius=20.0,
        is_online=False,
        ver_status="verified",
        rating=4.99,
        exp=10.0,
        jobs=100,
        skills=[(svc_puncture, "master")],
    )
    # Provider E: Pending/Unverified Vehicle Mechanic
    prov_e_user, prov_e = make_provider(
        "prove@example.test",
        "+919222200005",
        "Unverified Mechanic E",
        "Pending Garage",
        13.0835,
        80.2109,
        radius=20.0,
        is_online=True,
        ver_status="pending",
        rating=5.0,
        exp=4.0,
        jobs=0,
        skills=[(svc_puncture, "master")],
    )
    # Provider F: Far outside geofence (Madurai ~450 km away) with Plumbing capability
    prov_f_user, prov_f = make_provider(
        "provf@example.test",
        "+919222200006",
        "Far Plumber F",
        "Madurai Pipes",
        9.9252,
        78.1198,
        radius=15.0,
        is_online=True,
        ver_status="verified",
        rating=4.8,
        exp=5.0,
        jobs=25,
        skills=[(svc_plumbing, "master")],
    )

    db_session.commit()

    return {
        "cust1": cust1,
        "cust2": cust2,
        "cust1_token": create_access_token(subject=str(cust1.id), role="customer"),
        "cust2_token": create_access_token(subject=str(cust2.id), role="customer"),
        "prov_a_user": prov_a_user,
        "prov_a": prov_a,
        "prov_a_token": create_access_token(subject=str(prov_a_user.id), role="service_provider"),
        "prov_b_user": prov_b_user,
        "prov_b": prov_b,
        "prov_b_token": create_access_token(subject=str(prov_b_user.id), role="service_provider"),
        "prov_c_user": prov_c_user,
        "prov_c": prov_c,
        "prov_c_token": create_access_token(subject=str(prov_c_user.id), role="service_provider"),
        "prov_d_user": prov_d_user,
        "prov_d": prov_d,
        "prov_d_token": create_access_token(subject=str(prov_d_user.id), role="service_provider"),
        "prov_e_user": prov_e_user,
        "prov_e": prov_e,
        "prov_f_user": prov_f_user,
        "prov_f": prov_f,
        "svc_puncture": svc_puncture,
        "svc_breakdown": svc_breakdown,
        "svc_electrical": svc_electrical,
        "svc_plumbing": svc_plumbing,
    }


# ---------------------------------------------------------------------------
# MODULE 1: VALIDATION, SECURITY, PROFILE PERSISTENCE & ROLE SEPARATION
# ---------------------------------------------------------------------------

def test_module1_registration_negative_validations(client: TestClient):
    # 1. Empty payload -> 422
    assert client.post("/api/v1/auth/customer/register", json={}).status_code == 422
    # 2. Invalid email -> 422
    bad_email = client.post(
        "/api/v1/auth/customer/register",
        json={
            "email": "not-an-email",
            "phone_number": "+919000000111",
            "password": "ValidPass123",
            "full_name": "Valid User",
        },
    )
    assert bad_email.status_code == 422
    # 3. Weak passwords (numeric-only, alpha-only, whitespace-only) -> 422
    for weak_pw in ["12345", "12345678", "passwordonly", "        "]:
        r = client.post(
            "/api/v1/auth/customer/register",
            json={
                "email": f"weak_{abs(hash(weak_pw))}@example.test",
                "phone_number": f"+91901{abs(hash(weak_pw)) % 10000000:07d}",
                "password": weak_pw,
                "full_name": "Test User",
            },
        )
        assert r.status_code == 422, f"Weak password {weak_pw!r} should be rejected!"
    # 4. Whitespace full name / bad phone -> 422
    bad_name = client.post(
        "/api/v1/auth/provider/register",
        json={
            "email": "badname@example.test",
            "phone_number": "123",
            "password": "ValidPass123",
            "full_name": "   ",
        },
    )
    assert bad_name.status_code == 422


def test_module1_login_negative_and_tampered_jwt(client: TestClient, phase1_env):
    # Blank username/password -> 422
    assert client.post("/api/v1/auth/login", json={"username": "   ", "password": "   "}).status_code == 422
    # Invalid signature / role escalation attempt -> 401
    forged_token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxIiwicm9sZSI6ImFkbWluIn0.invalid_sig"
    r = client.get("/api/v1/users/me", headers={"Authorization": f"Bearer {forged_token}"})
    assert r.status_code == 401
    # Customer calling /auth/provider/login with customer account -> 403
    wrong_portal = client.post(
        "/api/v1/auth/provider/login",
        json={"username": "cust1@example.test", "password": "CustomerPass123!"},
    )
    assert wrong_portal.status_code == 403


def test_module1_users_me_update_role_fix_and_persistence(client: TestClient, phase1_env, db_session: Session):
    """Verifies bug fix in PUT /api/v1/users/me for service_provider role."""
    headers = {"Authorization": f"Bearer {phase1_env['prov_a_token']}"}
    res = client.put(
        "/api/v1/users/me",
        headers=headers,
        json={"full_name": "Mechanic Alpha Updated", "phone_number": "+919222200099"},
    )
    assert res.status_code == 200
    data = res.json()["data"]
    assert data["full_name"] == "Mechanic Alpha Updated"
    assert data["phone_number"] == "+919222200099"
    # Critical regression check: no accidental CustomerProfile created on provider!
    assert data["customer_profile"] is None
    assert data["provider_profile"] is not None

    # Verify DB persistence via fresh GET /users/me
    check = client.get("/api/v1/users/me", headers=headers)
    assert check.status_code == 200
    assert check.json()["data"]["full_name"] == "Mechanic Alpha Updated"


# ---------------------------------------------------------------------------
# MODULE 2: SERVICE DISCOVERY, BOOKING VALIDATION & CANCEL SYNC
# ---------------------------------------------------------------------------

def test_module2_discovery_and_booking_validation(client: TestClient, phase1_env):
    headers = {"Authorization": f"Bearer {phase1_env['cust1_token']}"}

    # Discovery checks
    assert client.get("/api/v1/services/categories/99999").status_code == 404
    assert client.get("/api/v1/services/items/nonexistent-service-slug").status_code == 404
    empty_search = client.get("/api/v1/services/items?search=nonexistentxyz999")
    assert empty_search.status_code == 200
    assert empty_search.json()["data"] == []

    # Invalid booking payloads
    assert client.post(
        "/api/v1/bookings",
        headers=headers,
        json={"pickup_address": "123 Anna Nagar", "service_latitude": 13.08, "service_longitude": 80.21},
    ).status_code == 422  # missing service_item_id and service_slug

    assert client.post(
        "/api/v1/bookings",
        headers=headers,
        json={
            "service_item_id": 99999,
            "pickup_address": "123 Anna Nagar",
            "service_latitude": 13.08,
            "service_longitude": 80.21,
        },
    ).status_code == 404

    assert client.post(
        "/api/v1/bookings",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "booking_type": "invalid_type",
            "pickup_address": "123 Anna Nagar",
            "service_latitude": 13.08,
            "service_longitude": 80.21,
        },
    ).status_code == 422

    # Scheduled without scheduled_time -> 400
    assert client.post(
        "/api/v1/bookings",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "booking_type": "scheduled",
            "pickup_address": "123 Anna Nagar",
            "service_latitude": 13.08,
            "service_longitude": 80.21,
        },
    ).status_code == 400

    # Naive ISO past datetime -> must return 400 cleanly (no 500 TypeError)
    naive_past = (datetime.now(timezone.utc) - timedelta(hours=3)).replace(tzinfo=None).isoformat()
    assert client.post(
        "/api/v1/bookings",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "booking_type": "scheduled",
            "scheduled_time": naive_past,
            "pickup_address": "123 Anna Nagar",
            "service_latitude": 13.08,
            "service_longitude": 80.21,
        },
    ).status_code == 400


def test_module2_cancel_expires_active_assignment(client: TestClient, phase1_env, db_session: Session):
    cust_headers = {"Authorization": f"Bearer {phase1_env['cust1_token']}"}
    prov_headers = {"Authorization": f"Bearer {phase1_env['prov_a_token']}"}

    b_res = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "pickup_address": "Anna Nagar West, Chennai",
            "service_latitude": 13.085,
            "service_longitude": 80.211,
        },
    )
    assert b_res.status_code == 201
    ref = b_res.json()["data"]["booking_reference"]

    # Provider A accepts
    assert client.post(f"/api/v1/provider/bookings/{ref}/accept", headers=prov_headers).status_code == 200

    # Customer sees assigned provider in GET /bookings/{ref}
    c_view = client.get(f"/api/v1/bookings/{ref}", headers=cust_headers)
    assert c_view.status_code == 200
    assert c_view.json()["data"]["assigned_provider_id"] == phase1_env["prov_a"].id
    assert c_view.json()["data"]["assigned_provider_name"] == "A1 Auto Works"

    # Customer cancels booking -> active assignment must become cancelled
    cancel_res = client.post(f"/api/v1/bookings/{ref}/cancel", headers=cust_headers, json={"reason": "No longer needed"})
    assert cancel_res.status_code == 200
    assert cancel_res.json()["data"]["status"] == "cancelled"

    booking_obj = db_session.query(Booking).filter(Booking.booking_reference == ref).first()
    assignments = db_session.query(ProviderAssignment).filter(ProviderAssignment.booking_id == booking_obj.id).all()
    assert all(a.status == "cancelled" for a in assignments)


# ---------------------------------------------------------------------------
# MODULE 3: OFFLINE GUARD, EXCLUSIVE DISPATCH, COMPLETION & CAPABILITIES
# ---------------------------------------------------------------------------

def test_module3_offline_exclusive_dispatch_and_completion_guards(client: TestClient, phase1_env, db_session: Session):
    cust_headers = {"Authorization": f"Bearer {phase1_env['cust1_token']}"}
    prov_a_headers = {"Authorization": f"Bearer {phase1_env['prov_a_token']}"}
    prov_b_headers = {"Authorization": f"Bearer {phase1_env['prov_b_token']}"}
    prov_d_headers = {"Authorization": f"Bearer {phase1_env['prov_d_token']}"}  # offline

    # Customer creates booking
    b_res = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "pickup_address": "12, 2nd Avenue, Anna Nagar",
            "service_latitude": 13.085,
            "service_longitude": 80.211,
        },
    )
    ref = b_res.json()["data"]["booking_reference"]

    # Offline Provider D cannot see open requests or accept
    reqs_d = client.get("/api/v1/provider/bookings/requests", headers=prov_d_headers)
    assert reqs_d.status_code == 200
    assert reqs_d.json()["data"] == []
    assert client.post(f"/api/v1/provider/bookings/{ref}/accept", headers=prov_d_headers).status_code == 400

    # Dispatch exclusively to Provider A
    client.post(f"/api/v1/matching/bookings/{ref}/match", headers=cust_headers)
    d_res = client.post(
        f"/api/v1/matching/bookings/{ref}/dispatch",
        headers=cust_headers,
        json={"provider_profile_id": phase1_env["prov_a"].id},
    )
    assert d_res.status_code == 200

    # Provider A sees exclusive offer; Provider B does NOT and cannot hijack
    reqs_a = client.get("/api/v1/provider/bookings/requests", headers=prov_a_headers).json()["data"]
    assert any(j["booking_reference"] == ref for j in reqs_a)
    reqs_b = client.get("/api/v1/provider/bookings/requests", headers=prov_b_headers).json()["data"]
    assert not any(j["booking_reference"] == ref for j in reqs_b)
    assert client.get(f"/api/v1/provider/bookings/{ref}", headers=prov_b_headers).status_code == 403
    assert client.post(f"/api/v1/provider/bookings/{ref}/accept", headers=prov_b_headers).status_code == 409

    # Provider A declines -> booking returns to 'matching' and becomes visible to Provider B!
    dec = client.post(f"/api/v1/provider/bookings/{ref}/decline", headers=prov_a_headers, json={"reason": "Busy"})
    assert dec.status_code == 200
    c_status = client.get(f"/api/v1/bookings/{ref}", headers=cust_headers).json()["data"]["status"]
    assert c_status == "matching"

    # Provider B accepts
    assert client.post(f"/api/v1/provider/bookings/{ref}/accept", headers=prov_b_headers).status_code == 200
    # Premature completion from 'accepted' -> 400
    assert client.post(f"/api/v1/provider/bookings/{ref}/complete", headers=prov_b_headers).status_code == 400

    # Advance through arrived -> complete -> double complete rejected
    assert client.put(f"/api/v1/provider/bookings/{ref}/status", headers=prov_b_headers, json={"status": "arrived"}).status_code == 200
    assert client.put(f"/api/v1/provider/bookings/{ref}/status", headers=prov_b_headers, json={"status": "in_progress"}).status_code == 200

    prev_count = phase1_env["prov_b"].completed_jobs_count
    comp = client.post(
        f"/api/v1/provider/bookings/{ref}/complete",
        headers=prov_b_headers,
        json={"final_price": 325.0, "completion_notes": "Done"},
    )
    assert comp.status_code == 200
    db_session.refresh(phase1_env["prov_b"])
    assert phase1_env["prov_b"].completed_jobs_count == prev_count + 1

    # Second completion call must fail with 400 and NOT double-increment count
    assert client.post(f"/api/v1/provider/bookings/{ref}/complete", headers=prov_b_headers).status_code == 400
    db_session.refresh(phase1_env["prov_b"])
    assert phase1_env["prov_b"].completed_jobs_count == prev_count + 1


def test_module3_provider_capabilities_crud(client: TestClient, phase1_env):
    headers = {"Authorization": f"Bearer {phase1_env['prov_b_token']}"}
    get_res = client.get("/api/v1/provider/capabilities", headers=headers)
    assert get_res.status_code == 200
    assert len(get_res.json()["data"]) == 1

    upd_res = client.put(
        "/api/v1/provider/capabilities",
        headers=headers,
        json={"service_slugs": ["car-puncture-repair", "car-breakdown-assistance"]},
    )
    assert upd_res.status_code == 200
    slugs = {c["service_slug"] for c in upd_res.json()["data"]}
    assert slugs == {"car-puncture-repair", "car-breakdown-assistance"}


# ---------------------------------------------------------------------------
# MODULE 4: AI/ML ELIGIBILITY, GEOFENCE, CROSS-CATEGORY, FALLBACK & E2E
# ---------------------------------------------------------------------------

def test_module4_eligibility_geofence_and_no_candidate_scenarios(client: TestClient, phase1_env, db_session: Session):
    headers = {"Authorization": f"Bearer {phase1_env['cust1_token']}"}

    # 1. Request Vehicle Puncture near Anna Nagar
    r_veh = client.post(
        "/api/v1/matching/recommend",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "customer_latitude": 13.085,
            "customer_longitude": 80.211,
            "max_distance_km": 30.0,
        },
    )
    assert r_veh.status_code == 200
    cands = r_veh.json()["data"]["candidates"]
    returned_ids = {c["provider_profile_id"] for c in cands}

    # Must include online, verified, skilled Providers A and B ONLY:
    assert phase1_env["prov_a"].id in returned_ids
    assert phase1_env["prov_b"].id in returned_ids
    # Must EXCLUDE Electrical Prov C (wrong category), Offline Prov D, Pending/Unverified Prov E, Far Prov F
    assert phase1_env["prov_c"].id not in returned_ids
    assert phase1_env["prov_d"].id not in returned_ids
    assert phase1_env["prov_e"].id not in returned_ids
    assert phase1_env["prov_f"].id not in returned_ids

    # Same-category matching (Car Breakdown -> Prov B has Car Puncture in same vehicle category)
    r_brk = client.post(
        "/api/v1/matching/recommend",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_breakdown"].id,
            "customer_latitude": 13.085,
            "customer_longitude": 80.211,
            "max_distance_km": 30.0,
        },
    )
    brk_cands = r_brk.json()["data"]["candidates"]
    assert brk_cands[0]["provider_profile_id"] == phase1_env["prov_a"].id

    # 2. Request Plumbing near Chennai -> only Plumber F is 450km away -> MUST return 0 candidates (no geofence bypass!)
    b_plumb = client.post(
        "/api/v1/bookings",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_plumbing"].id,
            "pickup_address": "Anna Nagar, Chennai",
            "service_latitude": 13.085,
            "service_longitude": 80.211,
        },
    )
    ref_plumb = b_plumb.json()["data"]["booking_reference"]
    m_plumb = client.post(f"/api/v1/matching/bookings/{ref_plumb}/match", headers=headers)
    assert m_plumb.status_code == 200
    assert m_plumb.json()["data"]["candidate_count"] == 0
    assert m_plumb.json()["data"]["candidates"] == []

    # Dispatch guards: cannot dispatch offline or unverified provider -> 400
    assert client.post(
        f"/api/v1/matching/bookings/{ref_plumb}/dispatch",
        headers=headers,
        json={"provider_profile_id": phase1_env["prov_d"].id},
    ).status_code == 400
    assert client.post(
        f"/api/v1/matching/bookings/{ref_plumb}/dispatch",
        headers=headers,
        json={"provider_profile_id": phase1_env["prov_e"].id},
    ).status_code == 400


def test_module4_analytical_fallback_consistency(client: TestClient, phase1_env, monkeypatch):
    """Verifies matching falls back cleanly when ML model artifact is unavailable."""
    monkeypatch.setattr(MatchingEngineService, "get_model", classmethod(lambda cls: None))
    headers = {"Authorization": f"Bearer {phase1_env['cust1_token']}"}
    res = client.post(
        "/api/v1/matching/recommend",
        headers=headers,
        json={
            "service_item_id": phase1_env["svc_puncture"].id,
            "customer_latitude": 13.085,
            "customer_longitude": 80.211,
        },
    )
    assert res.status_code == 200
    cands = res.json()["data"]["candidates"]
    assert len(cands) == 2
    scores = [c["match_score"] for c in cands]
    assert scores == sorted(scores, reverse=True)
    assert cands[0]["provider_profile_id"] == phase1_env["prov_a"].id


def test_e2e_phase1_customer_matching_provider_lifecycle(client: TestClient, phase1_env):
    """
    Complete Phase-1 Cross-Module Integration Workflow:
    Catalogue -> Customer Booking -> AI Match -> Dispatch -> Provider Accept -> Sequential Progress -> Completion -> Customer Sync.
    """
    cust_headers = {"Authorization": f"Bearer {phase1_env['cust1_token']}"}
    prov_headers = {"Authorization": f"Bearer {phase1_env['prov_a_token']}"}

    # 1. Catalogue Discovery
    cats = client.get("/api/v1/services/categories").json()["data"]
    assert len(cats) >= 3

    # 2. Customer creates booking
    b_res = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_slug": "car-puncture-repair",
            "pickup_address": "Anna Nagar Roundtana, Chennai",
            "service_latitude": 13.085,
            "service_longitude": 80.211,
            "problem_description": "Flat tyre emergency",
        },
    )
    assert b_res.status_code == 201
    ref = b_res.json()["data"]["booking_reference"]

    # 3. AI/ML Match & Dispatch top candidate
    match_res = client.post(f"/api/v1/matching/bookings/{ref}/match", headers=cust_headers)
    assert match_res.status_code == 200
    top_prov_id = match_res.json()["data"]["candidates"][0]["provider_profile_id"]
    assert top_prov_id == phase1_env["prov_a"].id

    disp_res = client.post(
        f"/api/v1/matching/bookings/{ref}/dispatch",
        headers=cust_headers,
        json={"provider_profile_id": top_prov_id},
    )
    assert disp_res.status_code == 200
    assert disp_res.json()["data"]["status"] == "assigned"

    # 4. Provider sees exclusive request & accepts
    reqs = client.get("/api/v1/provider/bookings/requests", headers=prov_headers).json()["data"]
    assert any(j["booking_reference"] == ref for j in reqs)
    acc = client.post(f"/api/v1/provider/bookings/{ref}/accept", headers=prov_headers)
    assert acc.status_code == 200
    assert acc.json()["data"]["status"] == "accepted"

    # 5. Customer immediately sees accepted status & provider info
    c_sync1 = client.get(f"/api/v1/bookings/{ref}", headers=cust_headers).json()["data"]
    assert c_sync1["status"] == "accepted"
    assert c_sync1["assigned_provider_name"] == "A1 Auto Works"

    # 6. Provider advances workflow on_the_way -> arrived -> in_progress -> completed
    for st in ["on_the_way", "arrived", "in_progress"]:
        r = client.put(f"/api/v1/provider/bookings/{ref}/status", headers=prov_headers, json={"status": st})
        assert r.status_code == 200
    comp = client.post(
        f"/api/v1/provider/bookings/{ref}/complete",
        headers=prov_headers,
        json={"final_price": 275.0, "completion_notes": "Tubeless plug applied"},
    )
    assert comp.status_code == 200

    # 7. Customer verifies completed status, billing, and complete audit trail
    c_final = client.get(f"/api/v1/bookings/{ref}", headers=cust_headers).json()["data"]
    assert c_final["status"] == "completed"
    assert float(c_final["final_price"]) == 275.0
    statuses_recorded = [h["to_status"] for h in c_final["status_history"]]
    assert statuses_recorded == [
        "requested",
        "matching",
        "assigned",
        "accepted",
        "on_the_way",
        "arrived",
        "in_progress",
        "completed",
    ]
