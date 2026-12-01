# FIXORA — Phase 2: Infrastructure Isolation & Startup Dependency Removal Report

**Date:** December 1, 2026  
**Project:** FIXORA — An AI-Powered Intelligent On-Demand Vehicle Mechanic and Home Services Platform  
**Active Git Branch:** `academic/phase1-main`  
**Recovery Branch Created:** `backup/pre-phase2-isolation` (at commit `bbb50b9`)  
**Primary Input:** FIXORA Phase 1 Emergency Infrastructure Connection Audit Report  
**Deliverable Scope:** Safe infrastructure isolation and startup dependency removal across `fixora-main`, `fixoraexpert-main`, `backend`, and `ml` without modifying external startup systems or beginning Phase 3 deployment/portal implementation.

---

## A. Executive Summary

Infrastructure isolation of the FIXORA academic project from the external startup Firebase project **`fixora-bb37d`** (`project_number: 266747151093`) has been executed and statically verified across both mobile apps (`fixora-main` and `fixoraexpert-main`), the Python FastAPI backend (`backend`), and the Machine Learning module (`ml`).

Before committing any changes, a Git recovery branch (`backup/pre-phase2-isolation` at `bbb50b9`) was created so all changes remain cleanly reversible.

### Current Isolation State

- **External Startup Firebase (`fixora-bb37d`) Network Connections — REMOVED:** Neither `fixora-main` nor `fixoraexpert-main` now compiles against Firebase SDKs (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_database`), applies `com.google.gms.google-services`, or ships `google-services.json`, `firebase.json`, or `firebase_options.dart`.
- **Silent Fallback & Unconditional Dual-Write Bugs — FIXED:**
  - Customer App (`fixora-main`) `AuthService` no longer silently falls back to Firebase Auth + Firebase Realtime Database (`fixora-bb37d`) when the local FastAPI backend is unreachable; it fails explicitly with a clear connection error.
  - Service Provider App (`fixoraexpert-main`) `TechnicianService.registerTechnician` no longer writes unconditionally to Cloud Firestore (`technicians` collection) and now sends the technician's actual registration password (`rawPassword`) instead of a hardcoded dummy password to FIXORA FastAPI.
- **API URL Configurability Added:** Both REST clients (`ApiService` in `fixora-main`, `FixoraApiClient` in `fixoraexpert-main`) now support `--dart-define=FIXORA_API_URL=...` overrides while retaining local emulator/desktop defaults (`10.0.2.2:8000` / `localhost:8000` / `127.0.0.1:8000`).
- **Remaining / Pending Items Explicitly Tracked:**
  - Three startup-dependent features whose Phase-II FIXORA backend replacements are not yet built remain **temporarily disabled / local-only** (`AuthService.sendPasswordResetEmail()`, `LiveTrackingScreen` real-time provider telemetry stream, `SosService` remote SOS dispatch).
  - Pre-production manual hardening items remain outside source-code isolation: rotating the development `JWT_SECRET_KEY` in `backend/.env`, provisioning real PostgreSQL credentials, switching Android `release` builds off `signingConfigs.debug` and `usesCleartextTraffic="true"`, retiring legacy client-side `CryptoUtil` / offline `SharedPreferences` demo caches in Phase II, and requesting your friend's startup team to purge test data and restrict keys inside **`fixora-bb37d`**.

---

## B. Confirmed Startup Infrastructure Dependencies

All dependencies below were re-verified against the source files prior to modification:

| ID | Dependency / Artifact | Category | Scope & Original Impact |
|---|---|---|---|
| **DEP-1** | Google Firebase Project `fixora-bb37d` (`project_number: 266747151093`) | Shared Startup BaaS | Core project bound to both mobile apps via `google-services.json`, `firebase_options.dart`, and `firebase.json` |
| **DEP-2** | Firebase Authentication (`fixora-bb37d.firebaseapp.com`) | Auth & Password Reset | Customer signup/login silent fallback, splash session check, password reset, and Provider logout hook |
| **DEP-3** | Firebase Realtime Database (`https://fixora-bb37d-default-rtdb.firebaseio.com`) | NoSQL RTDB | Customer fallback user profiles (`users/{uid}`) and legacy `providers/{id}` availability/location/requests |
| **DEP-4** | Cloud Firestore (`fixora-bb37d`, database `default`) | NoSQL Document DB | Unconditional Provider `technicians` writes/reads, startup collection auto-seeding, `job_requests`, `completed_jobs`, `notifications`, `test`, and `colEmergencyAlerts` |
| **DEP-5** | Gradle Plugin `com.google.gms.google-services` | Android Build Binding | Injected startup Firebase configuration into Android APK resources on both apps |
| **DEP-6** | Hardcoded Dummy Password on FastAPI Provider Signup | Integration Defect | `TechnicianService.registerTechnician` sent a static dummy string instead of the entered password while writing real hashes to Firestore |
| **DEP-7** | Hardcoded API Base URLs without `--dart-define` Override | Environment Config | Forced physical devices to fail `10.0.2.2:8000`, triggering external Firebase fallbacks |
| **DEP-8** | Development `JWT_SECRET_KEY` committed in `backend/.env.example` | Configuration Hygiene | Sample `.env.example` contained the exact development hex secret rather than a safe placeholder |

*(Suspected external Admin Web Backend hosted by your friend reading `fixora-bb37d` is external to this repository and cannot be directly inspected or modified.)*

---

## C. Dependency Removal / Isolation Matrix

| Name | Type | Application | File Location | Before State | Action Performed | After State | Verification Evidence | Status |
|---|---|---|---|---|---|---|---|---|
| **Firebase Core Init & Options** | SDK / Config | `fixora-main` | [main.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/main.dart), `lib/firebase_options.dart`, `firebase.json`, `android/app/google-services.json` | Called `Firebase.initializeApp(...)` targeting `fixora-bb37d` at boot | Removed `firebase_core` init/import and deleted `firebase_options.dart`, `firebase.json`, `google-services.json` | App boots directly into `ProviderScope` / `FixoraApp` with zero Firebase calls | Workspace scan shows 0 matches; `flutter analyze --no-pub` passes (0 issues) | **Isolated & Verified** |
| **Firebase Auth & RTDB Fallback** | Auth / DB | `fixora-main` | [auth_service.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/services/auth_service.dart) | Caught FastAPI errors and wrote/read `fixora-bb37d` Firebase Auth + RTDB `users/` | Removed `firebase_auth` / `firebase_database`; routed exclusively to `ApiService`; added `ProviderRegisterRequest` fields for provider toggle | Fails explicitly on backend unreachable; clears JWT on `signOut()`; password reset throws explicit migration notice | Code verified & `flutter analyze --no-pub` passes (0 issues) | **Isolated & Verified** *(Password reset disabled pending backend)* |
| **Splash Firebase Session Check** | Session / Auth | `fixora-main` | [splash_screen.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/screens/splash_screen.dart), [api_service.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/services/api_service.dart) | Checked `FirebaseAuth.currentUser` + RTDB `users/{uid}` | Replaced with `ApiService().fetchCurrentUser()` calling `GET /api/v1/auth/me` | Validates JWT session directly against FIXORA FastAPI | `flutter analyze --no-pub` passes (0 issues) | **Isolated & Verified** |
| **RTDB Provider Tracking & Bookings** | Real-Time DB | `fixora-main` | [app_state.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/providers/app_state.dart), [live_tracking_screen.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/screens/customer/live_tracking_screen.dart) | Read/wrote `providers/{id}/location` and `providers/{id}/requests` in RTDB | Removed `firebase_database` imports and RTDB listeners/writes; kept `ApiService` REST, `Geolocator`, and OSM `flutter_map` | Dispatch REST/GPS intact; live provider coordinate stream disabled pending Phase-II WebSocket | Workspace scan shows 0 active RTDB refs; `flutter analyze` passes | **Isolated & Verified** *(Live telemetry pending Phase-II)* |
| **User Role Normalization** | Model Mapping | `fixora-main` | [user_model.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/models/user_model.dart) | `roleFromString` omitted `'service_provider'`; stale Firestore comments | Added `'service_provider'` mapping and updated comments to JSON/Map | Consistent role deserialization between FastAPI & Flutter | `flutter analyze --no-pub` passes | **Fixed & Verified** |
| **Firebase Core & Firestore Auto-Seed** | SDK / Config | `fixoraexpert-main` | [main.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/main.dart), `lib/firebase_options.dart`, `firebase.json`, `android/app/google-services.json`, `lib/services/firebase_service.dart`, `lib/services/firebase_test_service.dart` | Initialized `fixora-bb37d` and called `seedInitialDataIfEmpty()` on every boot | Removed init & seeding calls; deleted `firebase_service.dart`, `firebase_test_service.dart`, `firebase_options.dart`, `firebase.json`, `google-services.json` | Boots purely with `SettingsProvider` local prefs init | Workspace scan shows 0 active Firebase refs; `flutter analyze` passes (0 issues) | **Isolated & Verified** |
| **Unconditional Firestore Technician Sync & Dummy Password** | Auth / DB / Bug | `fixoraexpert-main` | [technician_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/technician_service.dart), [register_screen.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/screens/auth/register_screen.dart), [technician_model.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/models/technician_model.dart) | Sent hardcoded dummy password to FastAPI and unconditionally queried/wrote `fixora-bb37d` Firestore `technicians` | Removed `FixoraFirebaseService`; passed `rawPassword` to FastAPI; added explicit FastAPI registration failure guard; updated `TechnicianModel.copyWith(id: ...)` | Registers exclusively via `FixoraApiClient.registerProvider` using real password + local session cache | `flutter analyze --no-pub` passes (0 issues) | **Isolated & Verified** *(Offline local cache remains for demo/offline logins)* |
| **Firestore Job, History & Notification Sync** | Job Operations | `fixoraexpert-main` | [job_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/job_service.dart) | Secondary Firestore reads/writes and `streamPendingRequests()` on `fixora-bb37d` | Replaced stream with 15s polling over `FixoraApiClient.fetchAvailableRequests()` + local cache; removed all `FixoraFirebaseService` calls | Zero Firestore network calls; FastAPI REST primary + `SharedPreferences` local cache | `flutter analyze --no-pub` passes (0 issues) | **Isolated & Verified** *(Offline local cache remains)* |
| **Firestore SOS Alert Broadcast** | Safety / SOS | `fixoraexpert-main` | [sos_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/sos_service.dart) | Wrote/resolved SOS alerts in Firestore `colEmergencyAlerts` | Removed `firebase_service.dart` import and Firestore alert push/resolve calls | Local SOS state + phone dialer preserved; remote broadcast disabled pending Phase-II endpoint | `flutter analyze --no-pub` passes | **Isolated & Verified** *(Remote SOS backend pending Phase-II)* |
| **Provider Logout & Screen Hooks** | Auth / UI | `fixoraexpert-main` | [auth_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/auth_service.dart), [edit_profile_screen.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/screens/profile/edit_profile_screen.dart), [settings_provider.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/settings_provider.dart), [service_requests_screen.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/screens/service_requests/service_requests_screen.dart) | `AuthService.signOut()` called `FixoraFirebaseService.signOut()`; `EditProfileScreen` fell back to Firestore | Replaced logout with `FixoraApiClient.clearToken()`; removed `FixoraFirebaseService` import and fallback reads; updated comments | Local & FastAPI JWT session only | `flutter analyze --no-pub` passes | **Isolated & Verified** |
| **Firebase Pubspec & Android Gradle Plugins** | Build / SDK | Both Apps | `pubspec.yaml`, `android/app/build.gradle.kts`, `android/settings.gradle.kts` | Declared `firebase_*` / `cloud_firestore` packages and `com.google.gms.google-services` | Removed all Firebase dependencies/plugins and re-ran `flutter pub get` | Zero Firebase/GMS artifacts in lockfiles or Gradle build scripts | `flutter pub get` + `flutter analyze --no-pub` exit 0 in both apps | **Isolated & Verified** |
| **Configurable API Base URL** | Environment | Both Apps | [api_service.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/services/api_service.dart), [fixora_api_client.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/fixora_api_client.dart) | Hardcoded `10.0.2.2:8000` / `localhost:8000` / `127.0.0.1:8000` | Added `const String.fromEnvironment('FIXORA_API_URL')` check before local defaults | Supports custom LAN/HTTPS backend targets via `--dart-define` | `flutter analyze --no-pub` passes | **Implemented & Verified** |
| **Backend Env Template Secret Hygiene** | Config Template | `backend` | [backend/.env.example](file:///d:/Final_Year_Project_Build/backend/.env.example) | Committed actual dev `JWT_SECRET_KEY` literal | Replaced literal with `CHANGE_ME_GENERATE_STRONG_RANDOM_SECRET` | Safe template in Git; actual `.env` rotation flagged as manual step | Inspected file lines 1–38 | **Cleaned** *(Actual `.env` key rotation pending)* |

---

## D. Customer Booking App (`fixora-main`)

- **Files Audited:** `pubspec.yaml`, `android/app/build.gradle.kts`, `android/settings.gradle.kts`, `android/app/google-services.json`, `firebase.json`, `lib/firebase_options.dart`, `lib/main.dart`, `lib/services/api_service.dart`, `lib/services/auth_service.dart`, `lib/screens/splash_screen.dart`, `lib/models/user_model.dart`, `lib/providers/app_state.dart`, `lib/screens/customer/live_tracking_screen.dart`, `lib/screens/signup_screen.dart`, `lib/screens/auth/customer_signup_screen.dart`, `lib/screens/otp_verification_screen.dart`, `lib/screens/auth/provider_registration_screen.dart`, `lib/services/sos_service.dart`.
- **Startup Connections Identified:**
  - `fixora-bb37d` initialization (`main.dart`, `firebase_options.dart`, `google-services.json`, `firebase.json`, Gradle `com.google.gms.google-services`).
  - Firebase Auth + RTDB `users/` silent fallback in `AuthService.signUp`/`signIn`, splash check in `SplashScreen`, and `sendPasswordResetEmail`.
  - Firebase RTDB `providers/` reads/writes in `AppState` and `LiveTrackingScreen`.
- **Changes Performed:**
  - Removed `firebase_core`, `firebase_auth`, `cloud_firestore`, and `firebase_database` from [pubspec.yaml](file:///d:/Final_Year_Project_Build/fixora-main/pubspec.yaml) and regenerated `pubspec.lock`.
  - Removed `com.google.gms.google-services` from [android/app/build.gradle.kts](file:///d:/Final_Year_Project_Build/fixora-main/android/app/build.gradle.kts) and [android/settings.gradle.kts](file:///d:/Final_Year_Project_Build/fixora-main/android/settings.gradle.kts).
  - Deleted `lib/firebase_options.dart`, `firebase.json`, and `android/app/google-services.json`.
  - Removed `Firebase.initializeApp(...)` from [main.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/main.dart).
  - Added `FIXORA_API_URL` `--dart-define` override and `fetchCurrentUser()` (`GET /api/v1/auth/me`) to [api_service.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/services/api_service.dart).
  - Replaced `SplashScreen` Firebase session check with `ApiService().fetchCurrentUser()` in [splash_screen.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/screens/splash_screen.dart).
  - Rewrote [auth_service.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/services/auth_service.dart) to call FIXORA FastAPI exclusively, fail explicitly on connection errors, properly populate `ProviderRegisterRequest` fields (`business_name`, `operating_city`) when `UserRole.provider` is selected, and clear JWT on `signOut()`.
  - Updated [user_model.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/models/user_model.dart) to handle `'service_provider'` roles cleanly.
  - Stripped `FirebaseDatabase` references from [app_state.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/providers/app_state.dart) and [live_tracking_screen.dart](file:///d:/Final_Year_Project_Build/fixora-main/lib/screens/customer/live_tracking_screen.dart).
- **Connections Remaining:** **Zero** active startup Firebase/external BaaS connections.
- **Functionality Affected:**
  - **Password Reset (`AuthService.sendPasswordResetEmail`):** Temporarily disabled with an explicit exception until FIXORA backend implements email/OTP password reset.
  - **Real-Time Provider Map Marker Stream (`LiveTrackingScreen`):** Live RTDB stream for incoming provider coordinates removed; customer GPS + OpenStreetMap tiles (`flutter_map`) remain functional pending Phase-II WebSocket telemetry.
  - **Offline Resilience:** Signup/login now strictly requires the FIXORA FastAPI server to be running and reachable (intended isolation behavior; no silent fallback to Firebase).
- **Validation Results:** `flutter analyze --no-pub` → `No issues found! (ran in 1.9s)`. Workspace regex scan found 0 active Firebase/startup matches.

---

## E. Service Provider App (`fixoraexpert-main`)

- **Files Audited:** `pubspec.yaml`, `android/app/build.gradle.kts`, `android/settings.gradle.kts`, `android/app/google-services.json`, `firebase.json`, `lib/firebase_options.dart`, `lib/main.dart`, `lib/services/fixora_api_client.dart`, `lib/services/firebase_service.dart`, `lib/services/firebase_test_service.dart`, `lib/services/auth_service.dart`, `lib/services/technician_service.dart`, `lib/services/job_service.dart`, `lib/services/sos_service.dart`, `lib/services/settings_provider.dart`, `lib/screens/auth/register_screen.dart`, `lib/screens/profile/edit_profile_screen.dart`, `lib/screens/service_requests/service_requests_screen.dart`, `lib/models/technician_model.dart`, `lib/models/job_request_model.dart`.
- **Startup Connections Identified:**
  - `fixora-bb37d` initialization (`main.dart`, `firebase_options.dart`, `google-services.json`, `firebase.json`, Gradle `com.google.gms.google-services`).
  - Unconditional Cloud Firestore seeding (`seedInitialDataIfEmpty`) and `FixoraFirebaseService` (`technicians`, `job_requests`, `completed_jobs`, `notifications`, `colEmergencyAlerts`, `test`).
  - Dummy password sent to FastAPI on `TechnicianService.registerTechnician`.
- **Changes Performed:**
  - Removed `firebase_core`, `cloud_firestore`, and `firebase_auth` from [pubspec.yaml](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/pubspec.yaml) and regenerated `pubspec.lock` and generated desktop plugin registrants.
  - Removed `com.google.gms.google-services` from [android/app/build.gradle.kts](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/android/app/build.gradle.kts) and [android/settings.gradle.kts](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/android/settings.gradle.kts).
  - Deleted `lib/firebase_options.dart`, `lib/services/firebase_service.dart`, `lib/services/firebase_test_service.dart`, `firebase.json`, and `android/app/google-services.json`.
  - Removed `Firebase.initializeApp(...)`, `FixoraFirebaseService.initialize()`, and `seedInitialDataIfEmpty(...)` from [main.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/main.dart).
  - Added `FIXORA_API_URL` `--dart-define` override to [fixora_api_client.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/fixora_api_client.dart).
  - Updated [register_screen.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/screens/auth/register_screen.dart) and [technician_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/technician_service.dart) to forward `rawPassword` to FastAPI, removed all `FixoraFirebaseService` calls across all methods, and ensured FastAPI registration failures return failure rather than registering locally/remotely anyway.
  - Added `String? id` support to `TechnicianModel.copyWith` in [technician_model.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/models/technician_model.dart).
  - Removed `FixoraFirebaseService` from [job_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/job_service.dart), replacing `streamNearbyRequestsForTechnician` with 15-second polling against `FixoraApiClient.fetchAvailableRequests()` + local cache.
  - Removed `FixoraFirebaseService` from [auth_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/auth_service.dart) (now calls `FixoraApiClient.clearToken()`), [sos_service.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/sos_service.dart), [edit_profile_screen.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/screens/profile/edit_profile_screen.dart), [settings_provider.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/services/settings_provider.dart), and [service_requests_screen.dart](file:///d:/Final_Year_Project_Build/fixoraexpert-main/fixoraexpert-main/lib/screens/service_requests/service_requests_screen.dart).
- **Connections Remaining:** **Zero** active startup Firebase/external BaaS connections. *(Two harmless plain-Dart `Map<String, dynamic> toFirestore()` method names remain on `JobRequestModel` and `TechnicianModel` with zero `cloud_firestore` dependency.)*
- **Functionality Affected:**
  - **SOS Remote Dispatch (`SosService`):** Emergency alerts are saved locally and phone dialer actions work, while remote backend alert broadcast awaits a dedicated FIXORA SOS endpoint in Phase II.
  - **Completed Jobs / Notifications Sync:** Reads/writes use local `SharedPreferences` cache alongside active FastAPI dashboard/job endpoints until dedicated backend sync endpoints replace local caching completely.
- **Validation Results:** `flutter analyze --no-pub` → `No issues found! (ran in 1.5s)`. Workspace regex scan found 0 active Firebase/startup matches.

---

## F. Backend (`backend/` and `ml/`)

- **Inspection Summary:** Re-verified `backend/.env`, `backend/.env.example`, `backend/app/core/config.py`, `backend/app/core/database.py`, `backend/app/api/v1/endpoints/auth.py`, `backend/app/services/auth_service.py`, `backend/app/websockets/` (empty), and `ml/`.
- **Startup Dependencies Found in `backend/` & `ml/`:** **None.** Neither `backend/` nor `ml/` contains Firebase Admin SDK, Supabase clients, startup URLs, or external webhooks.
- **Isolation Changes Performed:**
  - Redacted the development `JWT_SECRET_KEY` literal inside [backend/.env.example](file:///d:/Final_Year_Project_Build/backend/.env.example) to `CHANGE_ME_GENERATE_STRONG_RANDOM_SECRET`.
- **Remaining Items:**
  - `backend/app/core/config.py` still provides fallback defaults for local development when `.env` is absent; rotation of development credentials in `backend/.env` before deployment is listed under Section K.
  - Real-time WebSocket (`backend/app/websockets/`), password reset, and remote SOS endpoints do not exist yet and belong to Phase-II/later implementation.
- **Validation Results:** `pytest -q` inside `backend/` → **54 passed**, 2 warnings in 44.32s.

---

## G. Database

| Database / Store | Previous Role | Current Status | Replacement Needed |
|---|---|---|---|
| **Firebase Realtime Database (`fixora-bb37d`)** | Customer fallback users & legacy provider tracking | **Disconnected & Removed** from all mobile code/config | Phase-II WebSocket/telemetry persistence inside FIXORA backend |
| **Cloud Firestore (`fixora-bb37d`)** | Technician profiles, auto-seeded jobs, completed jobs, notifications, SOS alerts | **Disconnected & Removed** from all mobile code/config | FastAPI PostgreSQL/SQLite tables already cover core Users/Providers/Bookings; add SOS & notification endpoints in Phase II |
| **FIXORA SQLite (`backend/fixora.db`)** | Active local Phase-I backend DB (11 relational tables) | **Intact & Verified** (`54 passed` in `pytest -q`) | Retain for Phase-I local dev; migrate to FIXORA-owned PostgreSQL (`fixora_db`) for Phase-II/production |
| **Device `SharedPreferences` Caches** | Offline fallback (`@fixora_expert_technicians_v2`, `@fixora_job_requests_v2`, etc.) | **Retained** in Provider app without remote Firebase sync | Gradually retire offline mock/cache fallbacks in favor of pure FastAPI state during Phase II |

---

## H. Authentication

| Mechanism | Before Phase 2 | After Phase 2 | Status |
|---|---|---|---|
| **FIXORA FastAPI Auth (`/api/v1/auth/*`)** | Primary attempt; bypassed silently on Customer timeout; corrupted by dummy password on Provider signup | Authoritative registration, login, and `/auth/me` session verification for both apps; Provider sends real `rawPassword`; Customer handles `UserRole.provider` schema properly | **Active & Enforced** |
| **Startup Firebase Auth (`fixora-bb37d`)** | Customer signup/login/splash fallback, password reset, Provider signOut | Completely removed from both apps (`firebase_auth` package uninstalled) | **Removed** |
| **Password Reset Flow** | Delegated to Firebase Auth `sendPasswordResetEmail` | Disabled explicitly with migration notice (`AuthService.sendPasswordResetEmail`) | **Disabled Pending FIXORA Endpoint** |
| **Client-Side `CryptoUtil` (Provider App)** | Hardcoded HMAC secret/salt in `lib/core/utils/crypto_util.dart` used for offline session fallback | Still present for local offline cache fallback when FastAPI is unavailable; no longer dual-written to Firestore | **Local Fallback Only (Retire in Phase II)** |

---

## I. Configuration and Secrets

- **Removed Startup Secrets/Configs from Both Apps:**
  - Deleted `fixora-main/android/app/google-services.json`, `fixora-main/firebase.json`, and `fixora-main/lib/firebase_options.dart`.
  - Deleted `fixoraexpert-main/fixoraexpert-main/android/app/google-services.json`, `fixoraexpert-main/fixoraexpert-main/firebase.json`, and `fixoraexpert-main/fixoraexpert-main/lib/firebase_options.dart`.
- **Template Secret Sanitization:** Replaced the exposed development `JWT_SECRET_KEY` literal in [backend/.env.example](file:///d:/Final_Year_Project_Build/backend/.env.example) with `CHANGE_ME_GENERATE_STRONG_RANDOM_SECRET` (`POSTGRES_PASSWORD` already uses `YOUR_POSTGRES_PASSWORD_HERE`).
- **Environment-Based API URL Injection:** Both apps now accept `--dart-define=FIXORA_API_URL=<https://your-fixora-api/api/v1>` at build/run time rather than modifying source code per environment.
- **Note on Existing Development Secrets:** Local `backend/.env`, `backend/app/core/config.py` defaults, `fixoraexpert-main/.../crypto_util.dart`, and Android debug release signing keys were intentionally NOT broken mid-Phase-I and remain in Section K for manual pre-deployment rotation. Historical Git commits prior to `HEAD` (`academic/phase1-main`) still contain old `google-services.json` and `firebase_options.dart` snapshots.

---

## J. Files Changed

### Deleted Files (8 Startup Firebase Files)
1. `fixora-main/android/app/google-services.json` — Bound Android customer build to `fixora-bb37d`.
2. `fixora-main/firebase.json` — FlutterFire CLI project binding to `fixora-bb37d`.
3. `fixora-main/lib/firebase_options.dart` — Generated `fixora-bb37d` API keys/endpoints.
4. `fixoraexpert-main/fixoraexpert-main/android/app/google-services.json` — Bound Android provider build (`com.fixora.expert` & `com.example.fixora`) to `fixora-bb37d`.
5. `fixoraexpert-main/fixoraexpert-main/firebase.json` — FlutterFire CLI project binding to `fixora-bb37d`.
6. `fixoraexpert-main/fixoraexpert-main/lib/firebase_options.dart` — Generated `fixora-bb37d` API keys/endpoints.
7. `fixoraexpert-main/fixoraexpert-main/lib/services/firebase_service.dart` — Full Cloud Firestore & Firebase Auth wrapper class.
8. `fixoraexpert-main/fixoraexpert-main/lib/services/firebase_test_service.dart` — Firebase Firestore connectivity diagnostic utility.

### Modified Files (28 Project Source/Config/Generated Files + 1 Report File Added)
- **Backend:**
  - `backend/.env.example` — Replaced exposed development JWT key literal with safe placeholder.
- **Customer App (`fixora-main`):**
  - `fixora-main/pubspec.yaml` & `fixora-main/pubspec.lock` — Removed Firebase dependencies.
  - `fixora-main/android/app/build.gradle.kts` & `fixora-main/android/settings.gradle.kts` — Removed `com.google.gms.google-services`.
  - `fixora-main/lib/main.dart` — Removed `Firebase.initializeApp`.
  - `fixora-main/lib/services/api_service.dart` — Added `FIXORA_API_URL` override and `fetchCurrentUser()`.
  - `fixora-main/lib/screens/splash_screen.dart` — Switched startup auth check from Firebase to FastAPI `/auth/me`.
  - `fixora-main/lib/services/auth_service.dart` — Removed Firebase fallback; fixed provider role signup payload; disabled password reset cleanly.
  - `fixora-main/lib/models/user_model.dart` — Added `'service_provider'` role mapping and updated comments.
  - `fixora-main/lib/providers/app_state.dart` — Removed RTDB `providers/` sync calls.
  - `fixora-main/lib/screens/customer/live_tracking_screen.dart` — Removed RTDB live location stream.
- **Service Provider App (`fixoraexpert-main/fixoraexpert-main`):**
  - `fixoraexpert-main/fixoraexpert-main/pubspec.yaml` & `fixoraexpert-main/fixoraexpert-main/pubspec.lock` — Removed Firebase dependencies.
  - `fixoraexpert-main/fixoraexpert-main/android/app/build.gradle.kts` & `fixoraexpert-main/fixoraexpert-main/android/settings.gradle.kts` — Removed `com.google.gms.google-services`.
  - `fixoraexpert-main/fixoraexpert-main/macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake` — Auto-updated by `flutter pub get` after plugin removal.
  - `fixoraexpert-main/fixoraexpert-main/lib/main.dart` — Removed `Firebase.initializeApp` and Firestore auto-seeding.
  - `fixoraexpert-main/fixoraexpert-main/lib/services/fixora_api_client.dart` — Added `FIXORA_API_URL` override.
  - `fixoraexpert-main/fixoraexpert-main/lib/screens/auth/register_screen.dart` — Passed real `rawPassword` to registration service.
  - `fixoraexpert-main/fixoraexpert-main/lib/services/technician_service.dart` — Removed all `FixoraFirebaseService` calls; fixed registration password & explicit failure handling.
  - `fixoraexpert-main/fixoraexpert-main/lib/models/technician_model.dart` — Added `id` parameter to `copyWith`.
  - `fixoraexpert-main/fixoraexpert-main/lib/services/job_service.dart` — Removed Firestore calls; switched stream to 15s FastAPI polling + local cache.
  - `fixoraexpert-main/fixoraexpert-main/lib/services/auth_service.dart` — Replaced Firebase `signOut` with `FixoraApiClient.clearToken()`.
  - `fixoraexpert-main/fixoraexpert-main/lib/services/sos_service.dart` — Removed Firestore `colEmergencyAlerts` calls.
  - `fixoraexpert-main/fixoraexpert-main/lib/screens/profile/edit_profile_screen.dart`, `lib/services/settings_provider.dart`, `lib/screens/service_requests/service_requests_screen.dart` — Removed remaining Firestore imports/calls/comments.
- **Documentation Added:**
  - `FIXORA_Phase_2_Infrastructure_Isolation_Report.md` (this report).

---

## K. Manual Actions Required

Please perform these actions manually as appropriate:

1. **Coordinate Startup Cleanup with Your Friend (External System):**
   - Ask your friend to delete any test customer/technician accounts created during your testing inside their Firebase project **`fixora-bb37d`** (Firebase Auth, RTDB `users/`, Firestore `technicians`).
   - Recommend your friend restrict/rotate the exposed `fixora-bb37d` Firebase API keys and review Firestore/RTDB security rules, since `google-services.json` / `firebase_options.dart` previously lived in local commits.
2. **Rotate FIXORA Development Secrets Before Any Deployment:**
   - Generate a fresh `JWT_SECRET_KEY` (`openssl rand -hex 32`) in `backend/.env` and replace local dev database defaults when provisioning FIXORA's dedicated PostgreSQL instance (`fixora_db`).
   - Do not rely on `backend/app/core/config.py` dev defaults outside local testing.
3. **Android Release & Network Hardening (Pre-Release Phase):**
   - Create a FIXORA-owned Android release keystore (`key.jks`) instead of `signingConfigs.getByName("debug")` in both `android/app/build.gradle.kts` files.
   - Remove or restrict `android:usesCleartextTraffic="true"` in both `AndroidManifest.xml` files once HTTPS endpoints are deployed, and build/run with `--dart-define=FIXORA_API_URL=https://...` (or LAN IP during device testing).
4. **Verify Live Two-App Registration Smoke Test Locally:**
   - Start `python run_server.py` inside `backend/`, run both apps on emulators/devices, register a fresh Customer and Service Provider, and verify records appear solely in `backend/fixora.db` (and never in `fixora-bb37d`).

---

## L. Validation

All checks below ran **after the final code edits**:

| Target / Check | Command Executed | Outcome |
|---|---|---|
| **Workspace Firebase / Startup Reference Scan** | Python regex scan (`fixora-bb37d\|firebase\|firestore\|supabase\|appwrite\|google-services\|firebaseio`) across `fixora-main`, `fixoraexpert-main`, `backend`, `ml` | **Exit 0** — Zero active SDK imports, Gradle plugins, config files, or startup URLs remain (only explanatory comments, 1 doc comment mentioning AWS/Cloudinary/Firebase URL format in `problem_image_viewer.dart`, and 2 plain-Map `toFirestore()` helper names) |
| **Customer App Dependencies & Static Analysis** | `flutter analyze --no-pub` in `fixora-main` (following `flutter pub get`) | **Exit 0** — `No issues found! (ran in 1.9s)` |
| **Provider App Dependencies & Static Analysis** | `flutter analyze --no-pub` in `fixoraexpert-main/fixoraexpert-main` (following `flutter pub get`) | **Exit 0** — `No issues found! (ran in 1.5s)` |
| **Backend Automated Test Suite** | `pytest -q` in `backend` | **Exit 0** — `54 passed, 2 warnings in 44.32s` |

*(Note: Runtime live emulator/UI execution on Android devices was not launched during this isolation pass; static analysis and backend pytest suite verified all compilation and API contracts.)*

---

## M. Phase-I Module Safety

| Phase-I Module | Current Status | Notes |
|---|---|---|
| **Module 1 — User Access Management & Authentication** | **Intact (Improved)** | Customer & Provider registration/login route strictly to FIXORA FastAPI; Provider password mismatch fixed; only `ForgotPasswordScreen` / `sendPasswordResetEmail` is disabled pending FIXORA email/OTP reset |
| **Module 2 — Service Discovery & Booking** | **Intact** | `ApiService` category browsing, booking creation/management, and FastAPI endpoints unaffected; legacy RTDB `providers/...` writes stripped from `AppState`; OSM live tracking map loads without RTDB provider marker updates until Phase-II WebSocket telemetry |
| **Module 3 — Provider Operations & Job Fulfillment** | **Intact** | Job polling (`FixoraApiClient.fetchAvailableRequests`), accept/decline/complete REST calls, availability toggles, service-area updates, and dashboard stats remain functional without Firestore dual-writes; remote SOS alert dispatch awaits Phase-II SOS endpoint |
| **Module 4 — AI-Powered Technician Matching** | **Intact** | Backend matching endpoints and local Scikit-Learn pipeline (`ml/`) have zero Firebase dependencies and continue operating identically (`pytest -q`: 54 passed) |

---

## N. Remaining Startup Dependencies & Deferred Phase-II Items

Every residual item below is explicitly documented; **no claim is made that deployment hardening or Phase-II replacement features are already complete**:

1. **External Friend's System & `fixora-bb37d` Data (External / Out of Repo):** Historical test accounts previously written to `fixora-bb37d` and any keys/tokens inside your friend's Firebase console still exist on their infrastructure until deleted/rotated by them.
2. **Temporarily Disabled Startup-Backed Features Pending FIXORA Backend Implementation:**
   - **Customer Password Reset** (`fixora-main/lib/services/auth_service.dart` → `sendPasswordResetEmail`): Throws explicit unsupported notice until FIXORA backend provides `/auth/password-reset`.
   - **Real-Time Provider Coordinate Streaming** (`fixora-main/lib/screens/customer/live_tracking_screen.dart`): Needs FIXORA Phase-II WebSocket (`backend/app/websockets/`) implementation.
   - **Provider Remote SOS Alert Broadcast** (`fixoraexpert-main/.../lib/services/sos_service.dart`): Awaits dedicated FIXORA backend SOS alert endpoint.
3. **Retained Local / Offline Provider Fallbacks (Zero External Network Calls):**
   - `CryptoUtil` (`fixoraexpert-main/.../lib/core/utils/crypto_util.dart`) and local `SharedPreferences` demo/offline caches in `TechnicianService` and `JobService` remain device-local and should be phased out once all screens consume dedicated FastAPI endpoints exclusively.
   - `toFirestore()` plain-Map method names in `JobRequestModel` and `TechnicianModel` remain unused by Firestore and can be renamed (`toMap()`) cleanly during Phase II.
4. **Git Commit History & Deployment Credentials:** Prior commits in Git history before Phase 2 contain legacy Firebase configs; local dev `JWT_SECRET_KEY` and Android debug signing keys await manual rotation prior to any public/cloud release.

---

**STOPPED PER SECTION 17 STOP CONDITION.** No new backend endpoints, database recreations, Admin Web Portal implementation, or deployment actions have been started. Awaiting your review and confirmation before proceeding to the next phase.
