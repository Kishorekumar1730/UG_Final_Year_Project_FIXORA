import logging
import sys
from app.core.config import settings

def setup_logging():
    """Configure structured logging for the FIXORA backend."""
    log_level = logging.DEBUG if settings.DEBUG else logging.INFO
    
    # Standard format with ISO timestamp, level, logger name, and message
    log_format = "%(asctime)s [%(levelname)s] %(name)s: %(message)s"
    date_format = "%Y-%m-%d %H:%M:%S"
    
    logging.basicConfig(
        level=log_level,
        format=log_format,
        datefmt=date_format,
        handlers=[
            logging.StreamHandler(sys.stdout)
        ]
    )
    
    # Silence noisy third-party loggers
    logging.getLogger("uvicorn.access").setLevel(logging.INFO)
    logging.getLogger("sqlalchemy.engine").setLevel(logging.WARNING if not settings.DEBUG else logging.INFO)
    
    logger = logging.getLogger("fixora.backend")
    logger.info(f"Logging initialized in {settings.ENVIRONMENT} mode (Level: {logging.getLevelName(log_level)})")
    return logger

logger = setup_logging()
