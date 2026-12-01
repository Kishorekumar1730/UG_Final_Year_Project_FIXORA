import logging
import pathlib
import pytest
from pydantic import ValidationError
from fastapi.testclient import TestClient

from app.core.config import Settings
from app.core.logging import SensitiveDataFilter, redact_sensitive_text
from app.core.security_middleware import SlidingWindowRateLimiter


def test_invalid_environment_rejected():
    """Verify invalid ENVIRONMENT values fail configuration validation at startup."""
    with pytest.raises(ValidationError):
        Settings(ENVIRONMENT="invalid_env")


def test_invalid_port_and_prefix_rejected():
    """Verify malformed API prefix or out-of-range port fail validation."""
    with pytest.raises(ValidationError):
        Settings(API_V1_PREFIX="api/v1")
    with pytest.raises(ValidationError):
        Settings(BACKEND_PORT=70000)


def test_production_requires_hardened_secrets_and_debug_false():
    """Verify production refuses default/weak JWT secret, DEBUG=True, and wildcard CORS."""
    with pytest.raises(ValidationError):
        Settings(ENVIRONMENT="production", DEBUG=False)

    with pytest.raises(ValidationError):
        Settings(
            ENVIRONMENT="production",
            DEBUG=False,
            JWT_SECRET_KEY="short_secret",
        )

    with pytest.raises(ValidationError):
        Settings(
            ENVIRONMENT="production",
            DEBUG=True,
            JWT_SECRET_KEY="A" * 48,
        )

    with pytest.raises(ValidationError):
        Settings(
            ENVIRONMENT="production",
            DEBUG=False,
            JWT_SECRET_KEY="B" * 48,
            BACKEND_CORS_ORIGINS=["*"],
        )

    hardened = Settings(
        ENVIRONMENT="production",
        DEBUG=False,
        JWT_SECRET_KEY="C" * 48,
        BACKEND_CORS_ORIGINS=["https://fixora.example.edu"],
    )
    assert hardened.ENVIRONMENT == "production"
    assert hardened.DEBUG is False


def test_security_and_trace_headers_applied(client: TestClient):
    """Verify security headers, latency header, and X-Request-ID propagation."""
    res = client.get("/api/v1/health", headers={"X-Request-ID": "trace-abc-123"})
    assert res.status_code == 200
    assert res.headers.get("X-Request-ID") == "trace-abc-123"
    assert res.headers.get("X-Content-Type-Options") == "nosniff"
    assert res.headers.get("X-Frame-Options") == "DENY"
    assert res.headers.get("Referrer-Policy") == "strict-origin-when-cross-origin"
    assert "X-Process-Time-Sec" in res.headers


def test_auth_routes_disable_client_caching(client: TestClient):
    """Verify auth responses emit Cache-Control: no-store."""
    res = client.post(
        "/api/v1/auth/customer/login",
        json={"username": "nonexistent@example.com", "password": "BadPassword1!"},
    )
    assert res.status_code == 401
    assert res.headers.get("Cache-Control") == "no-store"


def test_cors_allowed_vs_disallowed_origins(client: TestClient):
    """Verify CORS allows configured dev origin and omits Access-Control for unknown origins."""
    allowed = client.options(
        "/api/v1/health",
        headers={
            "Origin": "http://localhost:3000",
            "Access-Control-Request-Method": "GET",
        },
    )
    assert allowed.headers.get("access-control-allow-origin") == "http://localhost:3000"

    disallowed = client.options(
        "/api/v1/health",
        headers={
            "Origin": "https://untrusted-origin.example",
            "Access-Control-Request-Method": "GET",
        },
    )
    assert "access-control-allow-origin" not in disallowed.headers


def test_validation_error_envelope_structure(client: TestClient):
    """Verify invalid JSON payload triggers standardized 422 VALIDATION_ERROR envelope."""
    res = client.post("/api/v1/auth/customer/login", json={})
    assert res.status_code == 422
    body = res.json()
    assert body["success"] is False
    assert body["error_code"] == "VALIDATION_ERROR"
    assert isinstance(body["details"], list)


def test_rate_limiter_sliding_window_and_reset():
    """Verify sliding-window limiter throttles bursts and resets cleanly."""
    limiter = SlidingWindowRateLimiter(max_requests=3, window_seconds=60)
    assert limiter.check("127.0.0.1", now=10.0) == (True, 2, 0)
    assert limiter.check("127.0.0.1", now=11.0) == (True, 1, 0)
    assert limiter.check("127.0.0.1", now=12.0) == (True, 0, 0)
    allowed, remaining, retry = limiter.check("127.0.0.1", now=13.0)
    assert allowed is False
    assert remaining == 0
    assert retry >= 1
    limiter.reset()
    assert limiter.check("127.0.0.1", now=14.0)[0] is True


def test_sensitive_data_log_filter_redaction():
    """Verify log filter masks Bearer tokens, DB credentials, and inline secrets."""
    raw = (
        "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.payload.sig "
        "db=postgresql+psycopg2://postgres:MySecretPass@localhost:5432/fixora_db "
        "JWT_SECRET_KEY=supersecretvalue123"
    )
    redacted = redact_sensitive_text(raw)
    assert "eyJhbGciOiJIUzI1NiJ9" not in redacted
    assert "MySecretPass" not in redacted
    assert "supersecretvalue123" not in redacted
    assert "[REDACTED]" in redacted

    record = logging.LogRecord(
        name="fixora.test",
        level=logging.INFO,
        pathname=__file__,
        lineno=1,
        msg="Token Bearer abc.def.ghi",
        args=(),
        exc_info=None,
    )
    assert SensitiveDataFilter().filter(record) is True
    assert "abc.def.ghi" not in str(record.msg)


def test_no_startup_firebase_or_external_references_in_backend():
    """Verify backend application code contains zero startup Firebase/Firestore references."""
    app_dir = pathlib.Path(__file__).resolve().parents[1]
    forbidden = ("fixora-bb37d", "firebase", "firestore", "firebaseio")
    for py_file in app_dir.rglob("*.py"):
        if py_file.name == "test_foundation_phase3.py":
            continue
        content = py_file.read_text(encoding="utf-8", errors="ignore").lower()
        for token in forbidden:
            assert token not in content, f"Unexpected '{token}' found in {py_file}"
