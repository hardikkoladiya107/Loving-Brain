# LovingBrain (V2)

Parenting companion mobile app built with Flutter and Firebase (Firestore, Auth, Cloud Functions Gen-2, Cloud Tasks, Storage, Crashlytics, Analytics).

## Prerequisites

- **Flutter SDK:** `/Users/imac/Documents/flutter_versions/flutter_3_47/bin/flutter` (Flutter `3.47.x` / Dart `>=3.8.1`)
- **Node.js:** `22` (for Cloud Functions under `functions/`)

## Local Setup

1. Install Dart/Flutter packages:
   ```bash
   /Users/imac/Documents/flutter_versions/flutter_3_47/bin/flutter pub get
   ```
2. Run code generation when editing `@freezed` models/states or assets:
   ```bash
   /Users/imac/Documents/flutter_versions/flutter_3_47/bin/flutter pub run build_runner build --delete-conflicting-outputs
   ```
3. Configure Cloud Functions secrets locally using `functions/.env` (see `functions/.env.example`):
   - `BREVO_API_KEY`
   - `OPENAI_API_KEY`
   - `REQUIRE_VERIFIED_PAYMENT` (`true` in production)
   - `APP_REVIEW_AUTH_ENABLED`, `APP_REVIEW_EMAIL`, `APP_REVIEW_OTP`
4. Android release signing requires `android/key.properties` pointing to the production upload keystore (debug fallback is disabled for release builds).
5. Web App Links / Universal Links deploy files sit under `web_landing/` (including `.well-known/apple-app-site-association` and `.well-known/assetlinks.json`).

## Verification

- Flutter analyzer:
  ```bash
  /Users/imac/Documents/flutter_versions/flutter_3_47/bin/flutter analyze --no-fatal-infos
  ```
- Flutter tests:
  ```bash
  /Users/imac/Documents/flutter_versions/flutter_3_47/bin/flutter test
  ```
- Cloud Functions lint & tests:
  ```bash
  npm --prefix functions ci
  npm --prefix functions run lint
  npm --prefix functions test
  ```
