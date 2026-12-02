# Physio Prime — Patient App (Android)

Android Flutter client for the PhysioPrime patient mobile app (`com.physioprime.app`).

## Requirements

- Flutter 3.47+ / Dart 3.13+
- JDK 17 & Android SDK (`compileSdk 36`, `minSdk 26`)

## Environment Setup

Copy `env.example.json` to `env.json` and set your Razorpay public key (`rzp_test_...` for development):

```bash
cp env.example.json env.json
```

*(Never commit `env.json`; only public client keys belong in `--dart-define`, and payment signature verification happens strictly on the backend.)*

## Run

```bash
flutter pub get
flutter run --flavor client --dart-define-from-file=env.json
```

## Release Build

```bash
flutter build apk --flavor client --release --dart-define-from-file=env.json
```

Release builds fall back to debug signing until `android/key.properties` is configured (see `android/key.properties.example`).

## Quality Checks

```bash
flutter analyze
flutter test
```
