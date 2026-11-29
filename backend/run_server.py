#!/usr/bin/env python
"""
FIXORA Backend Development Server Runner.
Launches the FastAPI application using Uvicorn ASGI server with hot reloading.
Configured with explicit sys.path and app_dir to prevent ModuleNotFoundError
in spawned reload worker processes on Windows.
"""
import os
import sys

# Ensure backend directory is in sys.path
BACKEND_DIR = os.path.dirname(os.path.abspath(__file__))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

# Ensure spawned reload child processes inherit the backend path on Windows
os.environ["PYTHONPATH"] = (
    BACKEND_DIR + os.pathsep + os.environ.get("PYTHONPATH", "")
)

if __name__ == "__main__":
    import uvicorn
    from app.core.config import settings

    host = settings.BACKEND_HOST
    port = settings.BACKEND_PORT

    print("=" * 60)
    print("  FIXORA FastAPI Backend Server (Hot-Reload Enabled)")
    print(f"  Directory: {BACKEND_DIR}")
    print(f"  URL:       http://{host}:{port}")
    print(f"  Docs:      http://localhost:{port}/docs")
    print(f"  Emulator:  http://10.0.2.2:{port}")
    print("=" * 60)

    uvicorn.run(
        "app.main:app",
        host=host,
        port=port,
        reload=True,
        app_dir=BACKEND_DIR,
        reload_dirs=[BACKEND_DIR],
        reload_includes=["*.py"],
        reload_excludes=[".*", "*_cache", "__pycache__", "*.db"],
    )
