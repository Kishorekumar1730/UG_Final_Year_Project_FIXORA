import logging
import re
import sys
from app.core.config import settings

_SENSITIVE_PATTERNS = [
    (re.compile(r"(Bearer\s+)[A-Za-z0-9\-_.~+/]+=*", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"([?&](?:token|password|secret|api_key)=)[^&\s]+", re.IGNORECASE), r"\1[REDACTED]"),
    (re.compile(r"(://[^:/\s]+:)[^@/\s]+(@)"), r"\1[REDACTED]\2"),
    (re.compile(r"((?:JWT_SECRET_KEY|POSTGRES_PASSWORD|password|secret_key)\s*[=:]\s*)[^\s,;'\"]+", re.IGNORECASE), r"\1[REDACTED]"),
]


def redact_sensitive_text(message: str) -> str:
    """Masks bearer tokens, credentials, and database passwords before log output."""
    sanitized = message
    for pattern, replacement in _SENSITIVE_PATTERNS:
        sanitized = pattern.sub(replacement, sanitized)
    return sanitized


class SensitiveDataFilter(logging.Filter):
    """Logging filter that scrubs credentials and tokens from emitted log records."""

    def filter(self, record: logging.LogRecord) -> bool:
        try:
            rendered = record.getMessage()
            redacted = redact_sensitive_text(rendered)
            if redacted != rendered:
                record.msg = redacted
                record.args = ()
        except Exception:
            pass
        return True


def setup_logging():
    """Configure structured logging with sensitive-data filtering for the FIXORA backend."""
    log_level = logging.DEBUG if settings.DEBUG else logging.INFO

    log_format = "%(asctime)s [%(levelname)s] %(name)s: %(message)s"
    date_format = "%Y-%m-%d %H:%M:%S"

    stream_handler = logging.StreamHandler(sys.stdout)
    stream_handler.addFilter(SensitiveDataFilter())

    logging.basicConfig(
        level=log_level,
        format=log_format,
        datefmt=date_format,
        handlers=[stream_handler],
        force=True,
    )

    logging.getLogger("uvicorn.access").setLevel(logging.INFO)
    logging.getLogger("sqlalchemy.engine").setLevel(
        logging.WARNING if not settings.DEBUG else logging.INFO
    )

    configured_logger = logging.getLogger("fixora.backend")
    configured_logger.addFilter(SensitiveDataFilter())
    configured_logger.info(
        f"Logging initialized in {settings.ENVIRONMENT} mode (Level: {logging.getLevelName(log_level)})"
    )
    return configured_logger


logger = setup_logging()
