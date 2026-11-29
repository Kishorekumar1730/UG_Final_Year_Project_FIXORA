@echo off
title FIXORA - Service Provider App (Emulator 5556)
cd /d "%~dp0fixoraexpert-main\fixoraexpert-main"
echo ========================================================
echo   Launching Provider App on emulator-5556
echo ========================================================
flutter run -d emulator-5556
pause
