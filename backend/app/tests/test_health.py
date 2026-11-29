from fastapi.testclient import TestClient


def test_root_endpoint(client: TestClient):
    """Verify that root / returns platform metadata and documentation links."""
    response = client.get("/")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "operational"
    assert "documentation" in data
    assert "swagger_ui" in data["documentation"]
    assert "endpoints" in data


def test_health_probe(client: TestClient):
    """Verify that /api/v1/health returns HTTP 200 and valid health payload."""
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert "version" in data
    assert "timestamp" in data
    assert "environment" in data


def test_readiness_probe_structure(client: TestClient):
    """Verify that /api/v1/health/ready returns a structured readiness response."""
    response = client.get("/api/v1/health/ready")
    # Response code is either 200 (if DB connected) or 503 (if DB offline in test environment)
    assert response.status_code in (200, 503)
    data = response.json()
    assert "services" in data
    assert "api_gateway" in data["services"]
    assert "database" in data["services"]
    assert "storage" in data["services"]


def test_database_health_endpoint_structure(client: TestClient):
    """Verify that /api/v1/health/db returns structured diagnostic response."""
    response = client.get("/api/v1/health/db")
    assert response.status_code in (200, 503)
    data = response.json()
    assert "connected" in data
    assert "status" in data
    assert "database_dialect" in data
    assert "latency_ms" in data
