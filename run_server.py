"""FIXORA Backend Server Runner.

Launches the FIXORA FastAPI backend with Uvicorn.
Automatically resolves sys.path and PYTHONPATH so the application can be
started from any working directory (root or backend) without
ModuleNotFoundError.
Restricts file watching exclusively to the backend/ directory to prevent
Flutter build events from triggering unwanted server reloads.
"""

import os
import sys

# Dynamically resolve paths regardless of where run_server.py is invoked from
FILE_DIR = os.path.dirname(os.path.abspath(__file__))

if os.path.basename(FILE_DIR).lower() == "backend":
    BACKEND_DIR = FILE_DIR
    WORKSPACE_ROOT = os.path.dirname(FILE_DIR)
else:
    WORKSPACE_ROOT = FILE_DIR
    BACKEND_DIR = os.path.join(WORKSPACE_ROOT, "backend")

# Ensure backend directory is first in sys.path
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

# Propagate PYTHONPATH to child processes (reloader & spawn worker processes)
os.environ["PYTHONPATH"] = (
    BACKEND_DIR + os.pathsep + os.environ.get("PYTHONPATH", "")
)

if __name__ == "__main__":
    import uvicorn

    print("=" * 65)
    print("  FIXORA - AI-Powered Intelligent Services Platform")
    print("  FastAPI Backend & ML Matching Engine")
    print("=" * 65)
    print(f"  Working Root : {WORKSPACE_ROOT}")
    print(f"  Backend Dir  : {BACKEND_DIR}")
    print("  Server URL   : http://localhost:8000")
    print("  API Docs     : http://localhost:8000/docs")
    print("  Emulator Host: http://10.0.2.2:8000")
    print("=" * 65)
    print("  Watching     : [backend] only (isolated from Flutter builds)")
    print("=" * 65)

    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        app_dir=BACKEND_DIR,
        reload_dirs=[BACKEND_DIR],
        reload_includes=["*.py"],
        reload_excludes=[
            ".*",
            "*_cache",
            "__pycache__",
            "*.db",
            "*.sqlite",
            "*.log",
        ],
    )
