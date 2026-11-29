import os
import sys

# Ensure backend directory is in sys.path so 'app' is discoverable anywhere
WORKSPACE_ROOT = os.path.dirname(os.path.abspath(__file__))
BACKEND_DIR = os.path.join(WORKSPACE_ROOT, "backend")

if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

# Set PYTHONPATH environment variable so spawned child processes (reloader) inherit it
os.environ["PYTHONPATH"] = (
    BACKEND_DIR + os.pathsep + os.environ.get("PYTHONPATH", "")
)

if __name__ == "__main__":
    import uvicorn

    print("=" * 60)
    print("  Starting FIXORA FastAPI Backend Server (Port 8000)")
    print("  Root: " + WORKSPACE_ROOT)
    print("  App Dir: " + BACKEND_DIR)
    print("=" * 60)

    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        app_dir=BACKEND_DIR,
    )
