# FIXORA FCM Configuration Guide

## 1. Completed Mobile Setup
- **Firebase Project**: `fixora-b4b23`
- **Customer App (`com.example.fixora`)**: App ID `1:696218282444:android:9a09c6b7d5ba018cbd1569`, config saved at `fixora-main/android/app/google-services.json`.
- **Expert App (`com.fixora.expert`)**: App ID `1:696218282444:android:b27c6827291adbb8bd1569`, config saved at `fixoraexpert-main/fixoraexpert-main/android/app/google-services.json`.

## 2. Backend Service Account Setup (Required for Live FCM Push)
1. Open **Firebase Console → Project Settings → Service accounts → Generate new private key**.
2. Save the downloaded JSON file to `backend/secrets/firebase-service-account.json` (excluded from Git).
3. Install `firebase-admin` in your backend Python environment (`pip install firebase-admin>=6.5.0`) and set `FIREBASE_CREDENTIALS_PATH=secrets/firebase-service-account.json` in `backend/.env`.
4. Note: Until the service-account JSON is placed on the backend, WebSocket real-time events and persistent in-app notifications continue to work, while FCM push deliveries are logged as `skipped`.
