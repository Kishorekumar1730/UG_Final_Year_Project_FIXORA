#!/usr/bin/env python
"""
FIXORA Platform - Root Backend Server Launcher.
Delegates cleanly to backend/run_server.py as the single source of truth.
"""
import os
import sys
import runpy

ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
BACKEND_DIR = os.path.join(ROOT_DIR, "backend")
TARGET_SCRIPT = os.path.join(BACKEND_DIR, "run_server.py")

if __name__ == "__main__":
    if BACKEND_DIR not in sys.path:
        sys.path.insert(0, BACKEND_DIR)
    os.environ["PYTHONPATH"] = (
        BACKEND_DIR + os.pathsep + os.environ.get("PYTHONPATH", "")
    )
    os.chdir(BACKEND_DIR)
    runpy.run_path(TARGET_SCRIPT, run_name="__main__")
