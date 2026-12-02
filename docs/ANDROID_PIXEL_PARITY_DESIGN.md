# Android pixel-parity with the iOS app — short design

## Goal
Make the Android app's UI identical to the iOS app. `ios/` (cloned from `SyraSys/Physio-Prime`) is the source of truth for all Dart code, assets and dependencies.

## Layout
- `android_app/` — the existing Android Flutter project (moved here from repo root).
- `ios/` — shallow clone of `SyraSys/Physio-Prime` (its own `.git`; iOS/macOS/web sources).
- `docs/` — shared planning docs, stays at repo root.

`android/` is Flutter's native platform folder, so it lives at `android_app/android/`; the name `android_app/` avoids clobbering it.

## Change
- Replace `android_app/lib/`, `android_app/assets/`, `android_app/test/`, `android_app/pubspec.yaml`, `android_app/pubspec.lock`, `android_app/analysis_options.yaml` with the versions in `ios/`.
- Keep `android_app/android/` untouched, except:
  - Remove the `doctor` product flavour from `android_app/android/app/build.gradle.kts` (no clinician code remains after the swap). Keep `client` flavour.
- Keep `applicationId = com.physioprime.app` and auth scheme `io.supabase.physioprime`. Backend is already identical (same API URL, Supabase project, Razorpay live key), so no config migration.
- Android manifest already declares camera, microphone, location and internet permissions — no change unless the build check fails.

## What is given up
- Clinician portal (~2,800 lines, including untracked `lib/doctor_app.dart`).
- Symptom-chat triage, offline cache/retry, Firebase push, WebView/HTML blog, and the 11 local tests.
- Local fonts (Inter, PlusJakartaSans) and hero video — replaced by the iOS app's assets.

## What is gained
- Exact iOS widgets, theme, fonts and images → parity is structural, not eyeballed.
- 6-step booking wizard, JaaS video calls, prescriptions, caretaker and payment flows.
- The iOS app's 9 tests; `flutter analyze` is clean there today.

## Verification before calling it done
1. `flutter pub get` inside `android_app/` on Flutter 3.47.9 / Dart 3.13.7 (iOS repo asks SDK `^3.10.0` — compatible).
2. `flutter analyze` — no issues.
3. `flutter test` — all pass.
4. `flutter build apk --flavor client --release` — patch Android native config only if the JaaS/geolocator plugins need it.

## Risks
- `material_ui` / `cupertino_ui` are pinned as `any` in the iOS app; copy its `pubspec.lock` so widget versions stay identical. If resolution changes, visuals may drift.
- `google_fonts` fetches fonts at runtime on first launch; parity assumes network access, same as the iOS build.
- This replaces the whole patient app, not a layer. Local-only features above are gone, not ported.
