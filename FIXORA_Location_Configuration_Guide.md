# FIXORA Location Configuration Guide

## 1. Geocoding & Maps Stack (Zero Paid API Key Required)
- **GPS**: `geolocator: ^14.0.2` (Android `FusedLocationProviderClient` / `LocationManager`).
- **Reverse & Forward Geocoding**: `geocoding: ^4.0.0` (Android native `Geocoder` — requires internet/Google Play Services on device/emulator; no Google Maps API key required).
- **Maps**: `flutter_map: ^8.3.0` + `latlong2: ^0.9.1` (OpenStreetMap tiles).

## 2. Android Permissions Configured
Both `fixora-main` and `fixoraexpert-main` include:
- `<uses-permission android:name="android.permission.INTERNET" />`
- `<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />`
- `<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />`

## 3. Backend Base URL Configuration
- Android Emulator: `http://10.0.2.2:8000/api/v1` (default).
- Physical Android Device: pass `--dart-define=FIXORA_API_URL=http://<YOUR_LAN_IP>:8000/api/v1` when running `flutter run` or `flutter build`.
