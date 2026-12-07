import json
from fastapi import APIRouter, Query, WebSocket, WebSocketDisconnect, status
from app.core.database import SessionLocal
from app.core.security import decode_access_token
from app.models.notification import Notification
from app.models.user import User
from app.services.realtime_service import realtime_manager

router = APIRouter()


@router.websocket("/ws")
async def websocket_endpoint(
    websocket: WebSocket,
    token: str = Query(..., description="JWT Bearer access token"),
):
    """
    Authenticated real-time WebSocket channel for FIXORA Customer & Expert apps.
    Supports heartbeat ('ping' -> 'pong') and missed-event recovery ('sync').
    """
    payload = decode_access_token(token)
    if not payload or not payload.get("sub"):
        await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
        return

    user_id = int(payload["sub"])
    db = SessionLocal()
    try:
        user = db.query(User).filter(User.id == user_id, User.is_active.is_(True)).first()
        if not user:
            await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
            return
    finally:
        db.close()

    await realtime_manager.connect(user_id, websocket)
    try:
        await websocket.send_text(
            json.dumps({"event_type": "connection.ready", "user_id": user_id})
        )
        while True:
            raw = await websocket.receive_text()
            if raw == "ping":
                await websocket.send_text(json.dumps({"event_type": "pong"}))
                continue
            try:
                msg = json.loads(raw)
            except Exception:
                continue
            if isinstance(msg, dict) and msg.get("action") == "sync":
                since_id = int(msg.get("last_notification_id") or 0)
                db_sync = SessionLocal()
                try:
                    missed = (
                        db_sync.query(Notification)
                        .filter(
                            Notification.recipient_user_id == user_id,
                            Notification.id > since_id,
                        )
                        .order_by(Notification.id.asc())
                        .limit(50)
                        .all()
                    )
                    for item in missed:
                        await websocket.send_text(
                            json.dumps(
                                {
                                    "notification_id": item.id,
                                    "event_type": item.event_type,
                                    "booking_id": item.booking_id,
                                    "booking_reference": item.booking_reference,
                                    "recipient_id": item.recipient_user_id,
                                    "title": item.title,
                                    "body": item.body,
                                    "created_at": item.created_at.isoformat()
                                    if item.created_at
                                    else None,
                                }
                            )
                        )
                finally:
                    db_sync.close()
    except WebSocketDisconnect:
        realtime_manager.disconnect(user_id, websocket)
    except Exception:
        realtime_manager.disconnect(user_id, websocket)
