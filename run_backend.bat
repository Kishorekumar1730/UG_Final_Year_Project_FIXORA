@echo off
title FIXORA - FastAPI Backend Server
cd /d "%~dp0backend"
echo ========================================================
echo   Starting FIXORA FastAPI Backend Server (Port 8000)
echo ========================================================
python -m uvicorn app.main:app --app-dir "%~dp0backend" --host 0.0.0.0 --port 8000 --reload
pause
