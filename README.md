# Bazar-Sodai v5 — Gemini AI + Flutter + Firebase

Complete grocery project with Gemini conversation, live catalogue recommendations,
Bangla/English UI, 40 bundled product photographs, customer/admin screens and offers.

**Start with [GEMINI_SETUP_BN.md](GEMINI_SETUP_BN.md).** The code is integrated;
your Firebase Console still needs AI Logic and App Check registration before live
AI replies work. No private Gemini API key is embedded or required in client code.

Open this extracted folder (the one containing `pubspec.yaml`) in VS Code:

```bash
flutter pub get
flutter run -d chrome --web-port=8081
```

On Windows, `RUN_CHROME.bat` runs these commands. Flutter 3.44+ / Dart 3.12+ required.
Offline sample UI: `flutter run -d chrome -t lib/ui_preview.dart` (catalogue only).

## Gemini features

- Firebase AI Logic using the Gemini Developer API backend; default model
  `gemini-3.5-flash-lite`, configurable through `GEMINI_MODEL`.
- Multi-turn Bangla, Banglish and English shopping/ingredient/meal conversations.
- Fresh catalogue context each turn, validated product IDs and canonical product
  cards showing current discounted prices/stock. AI prose may be inaccurate;
  verify product cards and the cart total.
- Three successful exchanges of in-memory history, reset button, input/request
  limits, timeout, safe disposal and clear quota/setup/network errors.
- Exact barcode/Product ID lookup and quick actions stay deterministic. AI failure
  shows a clearly labelled catalogue-search fallback; AI never changes the cart.
- App Check: local debug tokens, web release reCAPTCHA v3, Android release
  Play Integrity. The production site key must be supplied when building.

## Hosting on the Spark plan

Enable **Gemini Developer API** in Firebase AI Logic. Register App Check, then copy
`ai_config.example.json` to `ai_config.json` and fill in the public reCAPTCHA v3
site key. Never put a private Gemini key, reCAPTCHA secret or debug token there.

```bash
flutter build web --release --dart-define-from-file=ai_config.json
firebase login
firebase deploy --only hosting --project shawpno
```

The included original Firebase configuration points to **`shawpno`**. App branding
is Bazar-Sodai; the Firebase project, Android application ID, Dart package name and
existing admin login identity were preserved. For another Firebase project,
configure FlutterFire for that project first and deploy to the same ID. See the
Bangla guide for complete setup and commands, including Firebase CLI installation.

Spark/Gemini free tiers have quotas and model/region restrictions; this is not
unlimited free AI. No Functions deployment or billing upgrade is needed for this
client integration. Your Firebase account and live Gemini calls were not accessed
during development. Existing authentication and database rules are inherited from
the uploaded project; this update does not certify them for public production use.

## Checks

```bash
flutter analyze
flutter test --concurrency=1
```

See [VERIFICATION.md](VERIFICATION.md) for results and unverified device/cloud steps.

## Existing catalogue and UI features

- Compact white/green bilingual customer interface with a coral campaign banner and transparent grocery basket.
- One horizontal row of photographic categories, compact two-column product cards, green add buttons, saved-product hearts, a purple AI strip and scanner-focused bottom navigation.
- Real photographs for all 40 built-in catalogue entries, bundled locally in `assets/products/` and mapped by brand/name/unit. Existing Firestore records show them automatically when their catalogue identities match. Uploaded admin pictures still take priority.
- Direct admin Offers tab. Refunds remain in More and on the dashboard.
- Offer Studio has pinned Save/End buttons while preserving product/category targeting, occasions, bilingual names, schedules, custom banners and customer visibility.
- Saved products persist on the device separately for each account and are accessible from Account.

The orange discount banner appears when an admin creates an active offer. The offline preview includes an example offer; the production app does not invent discounts.

All catalogue photos are photographic reference images, not AI-generated packshots. Some packaging is representative; the MUM reference bottle is 500ml while the original sample SKU is 1.5L. See [ASSET_CREDITS.md](ASSET_CREDITS.md) and `assets/products/manifest.json` for provenance. Admin can upload an exact inventory photograph for any SKU.

See [START_HERE_BN.md](START_HERE_BN.md) for Bangla instructions. Publish the included Firestore rules once if you have not already installed the photo-enabled rules. Do not delete Firestore records or reload the demo catalogue to obtain these images.
