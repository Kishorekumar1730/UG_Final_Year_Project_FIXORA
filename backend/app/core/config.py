import os
from typing import List, Union
from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

# Base directory paths for cross-platform portability
_CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
_BACKEND_DIR = os.path.abspath(os.path.join(_CURRENT_DIR, "../.."))
_WORKSPACE_ROOT = os.path.abspath(os.path.join(_BACKEND_DIR, ".."))
_DEFAULT_UPLOADS = os.path.join(_BACKEND_DIR, "uploads")
_DEFAULT_ML_MODEL = os.path.join(
    _WORKSPACE_ROOT, "ml", "models", "matching_model.joblib"
)


class Settings(BaseSettings):
    """Centralized, type-safe application settings for FIXORA backend."""

    # Application Metadata
    PROJECT_NAME: str = "FIXORA Academic Platform"
    ENVIRONMENT: str = "development"
    DEBUG: bool = True
    API_V1_PREFIX: str = "/api/v1"

    # Server Binding
    BACKEND_HOST: str = "0.0.0.0"
    BACKEND_PORT: int = 8000

    # Database Configuration (PostgreSQL 18+)
    POSTGRES_USER: str = "postgres"
    POSTGRES_PASSWORD: str = "postgres"
    POSTGRES_HOST: str = "localhost"
    POSTGRES_PORT: int = 5432
    POSTGRES_DB: str = "fixora_db"
    DATABASE_URL: str = (
        "postgresql+psycopg2://postgres:postgres@localhost:5432/fixora_db"
    )

    # Test Database (SQLite in-memory or file for automated test isolation)
    TEST_DATABASE_URL: str = "sqlite:///./test_fixora.db"

    # JWT Authentication & Cryptographic Hashing
    JWT_SECRET_KEY: str = (
        "fixora_academic_jwt_secret_key_2026_secured_for_review4_demonstration"
    )
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 1440  # 24 hours

    # CORS Allowed Origins
    BACKEND_CORS_ORIGINS: List[str] = [
        "http://localhost",
        "http://localhost:3000",
        "http://localhost:8080",
        "http://127.0.0.1",
        "http://127.0.0.1:8000",
        "http://10.0.2.2",
        "http://10.0.2.2:8000",
    ]

    @field_validator("DEBUG", mode="before")
    @classmethod
    def parse_debug(cls, v: Union[bool, str]) -> bool:
        if isinstance(v, bool):
            return v
        if isinstance(v, str):
            val = v.strip().lower()
            if val in ("true", "1", "yes", "t", "on"):
                return True
            if val in ("false", "0", "no", "f", "off", "warn", "warning", "info", "error", "critical"):
                return False
        return True

    @field_validator("BACKEND_CORS_ORIGINS", mode="before")
    @classmethod
    def assemble_cors_origins(cls, v: Union[str, List[str]]) -> List[str]:
        if isinstance(v, str) and not v.startswith("["):
            return [i.strip() for i in v.split(",") if i.strip()]
        elif isinstance(v, list):
            return v
        return [
            "http://localhost",
            "http://localhost:3000",
            "http://localhost:8080",
            "http://127.0.0.1",
            "http://10.0.2.2:8000",
        ]

    # Storage & Uploads (dynamically resolved to project root)
    STATIC_UPLOADS_DIR: str = _DEFAULT_UPLOADS
    ML_MODEL_PATH: str = _DEFAULT_ML_MODEL

    model_config = SettingsConfigDict(
        env_file=(
            os.path.join(_BACKEND_DIR, ".env"),
            os.path.join(_WORKSPACE_ROOT, ".env"),
            ".env",
        ),
        env_file_encoding="utf-8",
        case_sensitive=True,
        extra="ignore",
    )


# Global settings singleton
settings = Settings()
