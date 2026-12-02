# PhysioPrime Doctor — Clinician Portal App (Android)

Standalone Android Flutter app for verified PhysioPrime physiotherapists and doctors (`com.physioprime.doctor`).

## Requirements

- Flutter 3.47+ / Dart 3.13+
- JDK 17 & Android SDK (`compileSdk 36`, `minSdk 26`)

## Run

```bash
flutter pub get
flutter run
```

## Release Build

```bash
flutter build apk --release
```

Output APK: `build/app/outputs/flutter-apk/app-release.apk`

Release builds fall back to debug signing until `android/key.properties` is configured (see `android/key.properties.example`).

## Quality Checks

```bash
flutter analyze
flutter test
```
