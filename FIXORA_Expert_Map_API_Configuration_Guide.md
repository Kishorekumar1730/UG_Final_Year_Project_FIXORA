# FIXORA Expert — Map API Configuration Guide

**Project:** `fixoraexpert-main`  
**Android Application ID:** `com.fixora.expert`  
**Date:** 2026-12-06  

## 1. Current Active Configuration (OpenStreetMap via `flutter_map`)
- `fixoraexpert-main` currently uses **`flutter_map: ^8.3.0`** with OpenStreetMap tile servers (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`, `userAgentPackageName: 'com.fixora.expert'`).
- **No API key is required** for local academic demonstration and emulator testing.
- *Production Note:* For high-volume commercial deployment, OSM's tile usage policy recommends a dedicated tile provider (e.g., MapTiler, Carto, or self-hosted tiles) or Google Maps SDK.

## 2. Optional Google Maps SDK Configuration (Manual Steps if Switching to Google Maps)
If you choose to switch from OpenStreetMap to Google Maps in the future:
1. **Account & Project:** Create or select a Google Cloud Platform project with billing enabled.
2. **Enable APIs:** Enable **Maps SDK for Android** in Google Cloud Console -> APIs & Services.
3. **Generate & Restrict API Key:**
   - Create an API key under *Credentials*.
   - Restrict by **Android apps** using:
     - Package name: `com.fixora.expert` (from `android/app/build.gradle.kts`)
     - SHA-1 signing fingerprint from your debug/release keystore (`keytool -list -v -keystore ~/.android/debug.keystore`).
4. **Configure Securely (Avoid Git Exposure):**
   - Store `MAPS_API_KEY=your_key` in `android/local.properties` (git-ignored) and inject via `manifestPlaceholders["MAPS_API_KEY"]` in `android/app/build.gradle.kts` -> `<meta-data android:name="com.google.android.geo.API_KEY" android:value="${MAPS_API_KEY}" />` in `AndroidManifest.xml`.
5. **Verify:** Run `flutter run` and confirm map tiles render without `Authorization failure` in `adb logcat`.
