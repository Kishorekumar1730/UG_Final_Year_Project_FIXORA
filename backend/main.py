"""FIXORA Backend Direct Launcher.

Allows running directly from within backend directory via:
    python main.py
    python -m app.main
"""

import os
import sys

BACKEND_DIR = os.path.dirname(os.path.abspath(__file__))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

os.environ["PYTHONPATH"] = (
    BACKEND_DIR + os.pathsep + os.environ.get("PYTHONPATH", "")
)

if __name__ == "__main__":
    import uvicorn

    print("=" * 60)
    print("  Starting FIXORA Backend Server from [backend] directory")
    print("  Server: http://localhost:8000 | Docs: http://localhost:8000/docs")
    print("=" * 60)

    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        app_dir=BACKEND_DIR,
        reload_dirs=[BACKEND_DIR],
        reload_includes=["*.py"],
    )
