import time
from typing import Generator, Dict, Any
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker, Session
from app.core.config import settings
from app.core.logging import logger

# Determine connection arguments based on database dialect
connect_args = {}
if settings.DATABASE_URL.startswith("sqlite"):
    connect_args["check_same_thread"] = False
    engine = create_engine(
        settings.DATABASE_URL,
        connect_args=connect_args,
        echo=False
    )
else:
    # Production-grade PostgreSQL connection pooling
    engine = create_engine(
        settings.DATABASE_URL,
        pool_size=10,
        max_overflow=20,
        pool_pre_ping=True,  # Validates connections before checkout to prevent stale disconnects
        pool_recycle=3600,   # Recycle connections after 1 hour
        echo=False
    )

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def get_db() -> Generator[Session, None, None]:
    """
    FastAPI dependency yielding a thread-local database session.
    Guarantees session cleanup upon request termination.
    """
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def check_database_connection() -> Dict[str, Any]:
    """
    Executes a real low-level query (SELECT 1) to verify live database connectivity.
    Returns latency, dialect, and connection health status.
    """
    start_time = time.time()
    try:
        with engine.connect() as connection:
            result = connection.execute(text("SELECT 1"))
            val = result.scalar()
            latency_ms = round((time.time() - start_time) * 1000, 2)
            
            # Determine database server version cleanly across dialects
            db_version = "Unknown"
            try:
                if engine.dialect.name == "sqlite":
                    ver_res = connection.execute(text("SELECT sqlite_version()"))
                    db_version = f"SQLite {ver_res.scalar()}"
                else:
                    ver_res = connection.execute(text("SELECT version()"))
                    db_version = str(ver_res.scalar()).split(",")[0]
            except Exception:
                pass
                
            return {
                "connected": True,
                "status": "healthy",
                "database_dialect": engine.dialect.name,
                "server_version": db_version,
                "latency_ms": latency_ms,
                "probe_result": val
            }
    except Exception as e:
        latency_ms = round((time.time() - start_time) * 1000, 2)
        logger.error(f"Database health check probe failed: {str(e)}")
        return {
            "connected": False,
            "status": "unhealthy",
            "database_dialect": engine.dialect.name,
            "latency_ms": latency_ms,
            "error": str(e)
        }
