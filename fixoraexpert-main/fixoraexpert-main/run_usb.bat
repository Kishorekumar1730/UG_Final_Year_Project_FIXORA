@echo off
set ADB="C:\Users\kalai\AppData\Local\Android\Sdk\platform-tools\adb.exe"
set FLUTTER="C:\Users\kalai\Downloads\flutter\bin\flutter.bat"
set JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"
if exist "%~dp0fixora_expert_flutter" cd /d "%~dp0fixora_expert_flutter"

echo ========================================================
echo       FIXORA EXPERT - USB WIRED RUN HELPER
echo ========================================================
echo.
echo Checking for USB connected Android devices...
%ADB% devices
echo.

echo Launching FIXORA EXPERT on your connected device...
%FLUTTER% run -d android
pause

