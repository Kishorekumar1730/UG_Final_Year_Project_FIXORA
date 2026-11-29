from app.core.config import Settings


def test_settings_initialization():
    """Verify that settings instantiate with valid defaults and correct types."""
    settings = Settings()
    assert settings.PROJECT_NAME == "FIXORA Academic Platform"
    assert settings.API_V1_PREFIX == "/api/v1"
    assert settings.BACKEND_PORT == 8000
    assert isinstance(settings.BACKEND_CORS_ORIGINS, list)
    assert len(settings.BACKEND_CORS_ORIGINS) > 0


def test_cors_origin_validator():
    """Verify that CORS validator handles both string and list formats correctly."""
    # Comma-separated string format
    s1 = Settings(BACKEND_CORS_ORIGINS="http://localhost:3000,http://10.0.2.2:8000")
    assert "http://localhost:3000" in s1.BACKEND_CORS_ORIGINS
    assert "http://10.0.2.2:8000" in s1.BACKEND_CORS_ORIGINS
    
    # List format
    s2 = Settings(BACKEND_CORS_ORIGINS=["http://localhost:8080"])
    assert s2.BACKEND_CORS_ORIGINS == ["http://localhost:8080"]
