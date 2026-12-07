from decimal import Decimal
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session
from app.models.service import ServiceCategory, ServiceItem


def _register_and_login(client: TestClient, email: str, phone: str, role: str, name: str) -> tuple[str, int]:
    reg_payload = {
        "email": email,
        "phone_number": phone,
        "full_name": name,
        "password": "Password123!",
        "role": role,
    }
    if role == "provider":
        reg_payload["operating_city"] = "Chennai"
        reg_payload["experience_years"] = 5
    res = client.post(f"/api/v1/auth/{role}/register", json=reg_payload)
    assert res.status_code in (200, 201), res.text
    data = res.json()["data"]
    token = data["access_token"]
    me_res = client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {token}"})
    assert me_res.status_code == 200
    return token, me_res.json()["data"]["id"]


def test_notifications_device_tokens_and_booking_sync(client: TestClient, db_session: Session):
    cat = ServiceCategory(slug="test-sync-cat", name="Test Sync Category", description="Test", is_active=True)
    db_session.add(cat)
    db_session.flush()
    item = ServiceItem(category_id=cat.id, slug="test-sync-item", name="Test Sync Item", description="Test", base_price=Decimal("250.00"), estimated_duration_minutes=30, is_active=True)
    db_session.add(item)
    db_session.commit()
    first_item_id = item.id

    cust_token, cust_id = _register_and_login(
        client, "sync_cust@fixora.com", "+919000000101", "customer", "Sync Customer"
    )
    prov_token, prov_id = _register_and_login(
        client, "sync_prov@fixora.com", "+919000000102", "provider", "Sync Expert"
    )

    # 1. Register FCM device tokens
    res = client.post(
        "/api/v1/notifications/devices",
        json={
            "device_token": "fcm_test_token_customer_1234567890",
            "app_type": "customer",
            "platform": "android",
        },
        headers={"Authorization": f"Bearer {cust_token}"},
    )
    assert res.status_code == 200
    assert res.json()["data"]["is_active"] is True

    # 2. Bring provider online with service area
    res = client.put(
        "/api/v1/provider/service-area",
        json={
            "operating_city": "Chennai",
            "service_radius_km": 15.0,
            "latitude": 13.0827,
            "longitude": 80.2707,
        },
        headers={"Authorization": f"Bearer {prov_token}"},
    )
    assert res.status_code == 200
    res = client.put(
        "/api/v1/provider/availability",
        json={"is_online": True},
        headers={"Authorization": f"Bearer {prov_token}"},
    )
    assert res.status_code == 200

    # 3. Customer creates booking -> triggers customer + provider notifications
    bk_res = client.post(
        "/api/v1/bookings/",
        json={
            "service_item_id": first_item_id,
            "pickup_address": "Test Street, Chennai",
            "service_latitude": 13.0850,
            "service_longitude": 80.2700,
            "booking_type": "instant",
        },
        headers={"Authorization": f"Bearer {cust_token}"},
    )
    assert bk_res.status_code in (200, 201), bk_res.text
    booking_ref = bk_res.json()["data"]["booking_reference"]

    # 4. Provider sees persistent booking.requested notification
    prov_notifs = client.get(
        "/api/v1/notifications",
        headers={"Authorization": f"Bearer {prov_token}"},
    )
    assert prov_notifs.status_code == 200
    prov_data = prov_notifs.json()["data"]
    assert prov_data["unread_count"] >= 1
    assert any(
        n["event_type"] == "booking.requested" and n["booking_reference"] == booking_ref
        for n in prov_data["notifications"]
    )

    # 5. Provider accepts booking -> triggers booking.accepted notification for customer
    acc_res = client.post(
        f"/api/v1/provider/bookings/{booking_ref}/accept",
        headers={"Authorization": f"Bearer {prov_token}"},
    )
    assert acc_res.status_code == 200, acc_res.text

    cust_notifs = client.get(
        "/api/v1/notifications",
        headers={"Authorization": f"Bearer {cust_token}"},
    )
    assert cust_notifs.status_code == 200
    cust_data = cust_notifs.json()["data"]
    assert any(
        n["event_type"] == "booking.accepted" and n["booking_reference"] == booking_ref
        for n in cust_data["notifications"]
    )

    # 6. Mark all read
    read_all = client.put(
        "/api/v1/notifications/read-all",
        headers={"Authorization": f"Bearer {cust_token}"},
    )
    assert read_all.status_code == 200
    after_read = client.get(
        "/api/v1/notifications",
        headers={"Authorization": f"Bearer {cust_token}"},
    )
    assert after_read.json()["data"]["unread_count"] == 0

    # 7. Deactivate device token
    del_res = client.request(
        "DELETE",
        "/api/v1/notifications/devices",
        json={"device_token": "fcm_test_token_customer_1234567890"},
        headers={"Authorization": f"Bearer {cust_token}"},
    )
    assert del_res.status_code == 200
    assert cust_id != prov_id

    # 8. WebSocket auth + ping/pong + missed-event sync
    with client.websocket_connect(f"/api/v1/ws?token={cust_token}") as ws:
        ready = ws.receive_json()
        assert ready["event_type"] == "connection.ready"
        ws.send_text("ping")
        pong = ws.receive_json()
        assert pong["event_type"] == "pong"
