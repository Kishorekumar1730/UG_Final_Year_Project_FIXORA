import time
import uuid
from collections import defaultdict, deque
from threading import Lock
from typing import Deque, Dict, Tuple

from fastapi import Request
from fastapi.responses import JSONResponse

_EXEMPT_RATE_LIMIT_PATHS = frozenset(
    {"/", "/api/v1/health", "/api/v1/health/db", "/api/v1/health/ready"}
)


class SlidingWindowRateLimiter:
    """Thread-safe in-memory sliding-window rate limiter keyed by client IP."""

    def __init__(self, max_requests: int = 240, window_seconds: int = 60) -> None:
        self.max_requests = max_requests
        self.window_seconds = window_seconds
        self._hits: Dict[str, Deque[float]] = defaultdict(deque)
        self._lock = Lock()

    def check(self, key: str, now: float | None = None) -> Tuple[bool, int, int]:
        """Records a hit and returns (allowed, remaining, retry_after_seconds)."""
        current = now if now is not None else time.monotonic()
        cutoff = current - self.window_seconds

        with self._lock:
            bucket = self._hits[key]
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()

            if len(bucket) >= self.max_requests:
                retry_after = max(1, int(self.window_seconds - (current - bucket[0])) + 1)
                return False, 0, retry_after

            bucket.append(current)
            remaining = max(0, self.max_requests - len(bucket))
            return True, remaining, 0

    def reset(self) -> None:
        """Clears tracked windows (used in automated tests)."""
        with self._lock:
            self._hits.clear()


def apply_security_headers(response, request_path: str, request_id: str) -> None:
    """Attaches standard HTTP security and trace headers to every API response."""
    response.headers["X-Request-ID"] = request_id
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
    response.headers["Permissions-Policy"] = "geolocation=(), microphone=(), camera=()"
    if "/auth/" in request_path:
        response.headers["Cache-Control"] = "no-store"


def resolve_request_id(request: Request) -> str:
    """Reuses a safe client-supplied X-Request-ID or generates a fresh UUID4 hex."""
    candidate = (request.headers.get("X-Request-ID") or "").strip()
    if candidate and len(candidate) <= 64 and candidate.replace("-", "").isalnum():
        return candidate
    return uuid.uuid4().hex


def build_rate_limit_response(request_id: str, retry_after: int) -> JSONResponse:
    """Builds a sanitized HTTP 429 envelope when request rate exceeds threshold."""
    resp = JSONResponse(
        status_code=429,
        content={
            "success": False,
            "error_code": "RATE_LIMIT_EXCEEDED",
            "message": "Too many requests. Please slow down and retry shortly.",
            "details": {"retry_after_seconds": retry_after},
        },
        headers={"Retry-After": str(retry_after)},
    )
    apply_security_headers(resp, "", request_id)
    return resp


def is_rate_limit_exempt(path: str) -> bool:
    """Returns True for health/liveness endpoints that must never be throttled."""
    return path in _EXEMPT_RATE_LIMIT_PATHS
