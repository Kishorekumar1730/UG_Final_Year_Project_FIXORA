@echo off
title FIXORA - Customer Booking App (Emulator 5554)
cd /d "%~dp0fixora-main"
echo ========================================================
echo   Launching Customer App on emulator-5554
echo ========================================================
flutter run -d emulator-5554
pause
