@echo off
title FIXORA - FastAPI Backend Server
cd /d "%~dp0"
echo ========================================================
echo   Starting FIXORA FastAPI Backend Server (Port 8000)
echo ========================================================
python run_server.py
pause
