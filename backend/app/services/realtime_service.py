import asyncio
import json
from typing import Any, Dict, List, Optional, Set
from fastapi import WebSocket
from app.core.logging import logger


class RealtimeConnectionManager:
    """
    Manages authenticated WebSocket connections keyed by user_id.
    Supports multiple simultaneous devices per user and thread-safe event dispatch
    from synchronous FastAPI service handlers.
    """

    def __init__(self) -> None:
        self._connections: Dict[int, Set[WebSocket]] = {}
        self._loop: Optional[asyncio.AbstractEventLoop] = None

    def set_event_loop(self, loop: asyncio.AbstractEventLoop) -> None:
        self._loop = loop

    async def connect(self, user_id: int, websocket: WebSocket) -> None:
        await websocket.accept()
        self._loop = asyncio.get_running_loop()
        self._connections.setdefault(user_id, set()).add(websocket)
        logger.info(f"[WS] User {user_id} connected (active sockets={len(self._connections[user_id])})")

    def disconnect(self, user_id: int, websocket: WebSocket) -> None:
        sockets = self._connections.get(user_id)
        if not sockets:
            return
        sockets.discard(websocket)
        if not sockets:
            self._connections.pop(user_id, None)
        logger.info(f"[WS] User {user_id} disconnected")

    def has_active_connection(self, user_id: int) -> bool:
        return bool(self._connections.get(user_id))

    async def send_to_user(self, user_id: int, payload: Dict[str, Any]) -> bool:
        sockets = list(self._connections.get(user_id, set()))
        if not sockets:
            return False
        message = json.dumps(payload, default=str)
        delivered = False
        for ws in sockets:
            try:
                await ws.send_text(message)
                delivered = True
            except Exception as exc:
                logger.warning(f"[WS] Send error for user {user_id}: {exc}")
                self.disconnect(user_id, ws)
        return delivered

    def publish_sync(self, user_id: int, payload: Dict[str, Any]) -> bool:
        """Schedules an async WebSocket send from synchronous FastAPI endpoint threads."""
        if not self._connections.get(user_id):
            return False
        loop = self._loop
        if loop is None or loop.is_closed():
            return False
        try:
            asyncio.run_coroutine_threadsafe(self.send_to_user(user_id, payload), loop)
            return True
        except Exception as exc:
            logger.warning(f"[WS] Schedule error for user {user_id}: {exc}")
            return False

    def publish_many_sync(self, user_ids: List[int], payload: Dict[str, Any]) -> None:
        for uid in set(user_ids):
            self.publish_sync(uid, payload)


realtime_manager = RealtimeConnectionManager()
