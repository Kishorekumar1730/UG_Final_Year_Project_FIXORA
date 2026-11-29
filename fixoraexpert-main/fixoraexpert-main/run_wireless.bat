@echo off
set ADB="C:\Users\kalai\AppData\Local\Android\Sdk\platform-tools\adb.exe"
set FLUTTER="C:\Users\kalai\Downloads\flutter\bin\flutter.bat"
set JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"

echo ========================================================
echo       FIXORA EXPERT - WIRELESS RUN HELPER
echo ========================================================
echo.
echo Make sure your phone and PC are connected to the SAME Wi-Fi network.
echo.
echo Select your wireless connection mode:
echo   [1] Android 11+ Wireless Debugging (with Pairing Code - NO CABLE)
echo   [2] Android 11+ Already Paired (Connect using IP and Port)
echo   [3] Android 10 or older / USB Initial Setup (TCP/IP Port 5555)
echo.
set /p mode="Enter choice [1, 2, or 3]: "

if "%mode%"=="1" goto pair_code
if "%mode%"=="2" goto connect_only
if "%mode%"=="3" goto tcpip_setup
goto end

:pair_code
echo.
echo On your phone:
echo 1. Settings -> Developer Options -> Wireless debugging (Turn ON)
echo 2. Tap "Wireless debugging" -> Tap "Pair device with pairing code"
echo 3. Note down the IP address, Port, and 6-digit code shown.
echo.
set /p pair_ip="Enter IP address and Pairing Port (e.g. 10.65.196.xxx:xxxxx): "
%ADB% pair %pair_ip%
echo.
set /p connect_ip="Enter the main IP address and Port from Wireless Debugging screen: "
%ADB% connect %connect_ip%
goto check_and_run

:connect_only
echo.
set /p connect_ip="Enter IP address and Port (e.g. 10.65.196.xxx:xxxxx): "
%ADB% connect %connect_ip%
goto check_and_run

:tcpip_setup
echo.
echo Connect your phone with USB cable first, then press any key...
pause
%ADB% tcpip 5555
echo.
echo Disconnect the USB cable now.
set /p phone_ip="Enter your phone's Wi-Fi IP address (e.g. 10.65.196.xxx): "
%ADB% connect %phone_ip%:5555
goto check_and_run

:check_and_run
echo.
echo Checking connected devices...
%ADB% devices
echo.
echo Starting Flutter app on your wireless device...
%FLUTTER% run
goto end

:end
pause

