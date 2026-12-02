# PhysioPrime — Android Mobile Monorepo

Official Android Flutter monorepo for **PhysioPrime**, containing both the patient-facing mobile app and the standalone clinician portal app.

## Repository Structure

| Directory | App Name | Application ID | Description |
|---|---|---|---|
| [`android_app/`](./android_app) | **Physio Prime** (Patient App) | `com.physioprime.app` | Patient booking wizard, doctor discovery, symptom/condition catalogue, home caretaker & nursing inquiry, JaaS HD video consultations, digital prescriptions, and Razorpay checkout. |
| [`doctor_app/`](./doctor_app) | **PhysioPrime Doctor** (Clinician Portal) | `com.physioprime.doctor` | Doctor overview & analytics, appointment & clinical workflow management, weekly availability schedule, prescription authoring, JaaS telehealth room, earnings, and profile management. |
| [`docs/`](./docs) | Shared Documentation | — | API contracts, design system tokens, feature scope, and motion guidelines. |

*(Note: The iOS build is maintained in a separate repository.)*

---

## Prerequisites

- **Flutter:** `3.47.9` (Channel `stable`) / **Dart:** `3.13.7`
- **JDK:** Java 17
- **Android SDK:** `compileSdk 36`, `minSdk 26`

---

## Quick Start

### 1. Patient App (`android_app/`)

```bash
cd android_app
cp env.example.json env.json
# Add your test Razorpay public key (rzp_test_...) to env.json under RAZORPAY_KEY_ID

flutter pub get
flutter run --flavor client --dart-define-from-file=env.json
```

**Build Release APK:**
```bash
cd android_app
flutter build apk --flavor client --release --dart-define-from-file=env.json
```
Output: `android_app/build/app/outputs/flutter-apk/app-client-release.apk`

---

### 2. Doctor Portal App (`doctor_app/`)

```bash
cd doctor_app
cp env.example.json env.json

flutter pub get
flutter run
```

**Build Release APK:**
```bash
cd doctor_app
flutter build apk --release
```
Output: `doctor_app/build/app/outputs/flutter-apk/app-release.apk`

---

## Running Static Analysis & Tests

```bash
# Patient App
cd android_app
flutter analyze
flutter test

# Doctor App
cd ../doctor_app
flutter analyze
flutter test
```

---

## Release Signing (Play Store)

For local development and internal review builds, release builds automatically fall back to debug signing when `android/key.properties` is absent.

For Play Store production builds:
1. Copy `android/key.properties.example` to `android/key.properties` inside `android_app/` or `doctor_app/`.
2. Place your `.jks` keystore file locally (never commit `.jks` or `key.properties` — both are gitignored).
