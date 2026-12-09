# Bazar-Sodai v5 verification

Verified 8 December 2026 using Flutter 3.50.1 / Dart 3.14.0.

- `flutter analyze --no-pub`: no issues found.
- `flutter test --no-pub --concurrency=1 --dart-define=CAPTURE_UI=true`:
  **all 27 tests passed**, including 11 new AI service/UI tests. Normal runs
  pass 26 tests and skip only the optional screenshot export.
- Full `lib/main.dart` release web build: successful; Wasm dry-run also passed.
  The build used the nonfunctional public placeholder site key
  `build-verification-only` to compile the release App Check provider branch.
  This was a compilation check, not a successful live App Check/Gemini request.
  Build output is excluded from this source ZIP; build with your actual public
  site key before deploying.
- New tests cover response parsing, unknown/duplicate product rejection,
  six-product cap, current discounted catalogue prices, bounded follow-up
  history, failed requests, input validation, timeout recovery, concurrent
  request prevention, conversation reset, deterministic ID/barcode lookup,
  clear quota fallback and no AI-initiated cart changes.
- Chat UI tests cover a small phone, request-time input locking, reply display,
  reset, and closing the Bangla chat during an in-flight request.
- Existing photo, offer pricing/scheduling, saved products, localization,
  validation and small-phone customer/admin tests continue to pass.
- Real sample-data UI screenshots in `docs/previews/` were regenerated with
  Bazar-Sodai branding. They are rendered Flutter screens, not live cloud proof.
- Web title/manifest, Android display label, visible logo, customer/admin text,
  assistant identity and launch labels use Bazar-Sodai. Existing package/app IDs,
  Firebase credentials/configuration and admin login email were preserved.
- The source archive contains no pasted private AQ-style key or build caches.

Not performed: Firebase Console account changes, live Gemini requests, real
App Check attestation, deployment, Android APK/device checks, or two-device live
Firebase synchronization. These require the owner's project/device setup.
See `GEMINI_SETUP_BN.md` for the remaining steps. App Check/AI setup errors leave
catalogue quick actions available. Existing authentication/rules are inherited;
this integration is not a production-security audit of the original project.
