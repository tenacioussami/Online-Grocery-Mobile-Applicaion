# Bazar-Sodai v5 — Gemini চালু ও Firebase Spark-এ deploy

এই project-এ Gemini chat-এর code যুক্ত করা আছে। তোমার Firebase account-এ নিচের setup না করা পর্যন্ত live Gemini উত্তর পাওয়া যাবে না। Login, catalogue ও quick search আগের মতো চলে। এটি source ZIP, live database export নয়।

## ১. সঠিক folder ও Firebase project

ZIP Extract করে **Bazar_Sodai_Gemini_v5** folder-টি VS Code-এ খোলো। এই folder-এই `pubspec.yaml`, `lib/`, `web/` ও `firebase.json` আছে। `mobile/` বা `functions/` folder-এ যেতে হবে না।

এই ZIP-এর আসল Firebase configuration-এর project ID **`shawpno`**। App-এর display name এখন **Bazar-Sodai**; Firebase project ID, Android application ID এবং আগের admin login email অপরিবর্তিত আছে। Firebase Console-এ `shawpno` project-এই AI Logic ও App Check setup করো।

তোমার ইচ্ছা যদি আগের screenshot-এর `shwapno-grocery` project ব্যবহার করা হয়, আগে `flutterfire configure --project=shwapno-grocery --platforms=android,web` চালিয়ে সেই project-এর configuration তৈরি করো। নতুন project-এ পুরোনো users/products/orders নিজে থেকে চলে যাবে না। নিচের deploy command-এও একই project ID দিতে হবে। শুধু name বা একটি `projectId` string edit করে project বদলাবে না।

Flutter 3.44+ / Dart 3.12+ দরকার। এই সংস্করণ Flutter 3.50.1-এ পরীক্ষা করা হয়েছে।

## ২. Firebase AI Logic enable

1. [Firebase Console](https://console.firebase.google.com/) → সঠিক project খোলো।
2. **AI services → AI Logic → Get started** যাও। Console-এর search থেকেও AI Logic খুঁজতে পারো।
3. **Gemini Developer API** provider বেছে setup শেষ করো। Spark-এর জন্য Agent Platform/Vertex AI provider বেছে নিও না।
4. Firebase Console-কে প্রয়োজনীয় APIs enable করতে দাও। **Cloud Billing account link করবে না**, যদি free Spark plan-এ থাকতে চাও।
5. Code-এর default model `gemini-3.5-flash-lite`; এটি documentation-এ billing ছাড়াই ব্যবহারযোগ্য text model হিসেবে তালিকাভুক্ত। Free quota সীমিত; model/access/region ও quotas সময়ের সঙ্গে বদলাতে পারে।

**ব্যক্তিগত Gemini API key app-এ paste করতে হবে না।** `firebase_ai` SDK ও Firebase AI Logic proxy ব্যবহৃত হয়েছে। আগে chat-এ দেওয়া key-টি যেখানে তৈরি করেছিলে, সেখান থেকে revoke/delete করো। নতুন private key chat বা GitHub-এ দিও না। Firebase web configuration-এর `apiKey` এবং reCAPTCHA **site key** client configuration; এগুলো private Gemini key নয়।

## ৩. Chrome-এ local test: App Check debug token

AI Logic-এর জন্য App Check প্রয়োজন। Local Chrome debug build নিজে `WebDebugProvider` ব্যবহার করে; production build কখনো debug provider ব্যবহার করে না।

Project folder-এর VS Code Git Bash terminal-এ এক লাইন করে চালাও:

```bash
flutter pub get
flutter run -d chrome --web-port=8081
```

অথবা Windows-এ `RUN_CHROME.bat` double-click করো। Port 8081 ব্যস্ত থাকলে `--web-port=8082` দাও।

1. App-এ login করে **Ask Bazar-Sodai AI** খোলো, একটি প্রশ্ন পাঠাও।
2. Chrome **F12 → Console**-এ `AppCheck debug token` খোঁজো। Token প্রথম App Check request-এর সময় আসে।
3. Firebase Console → **Security → App Check → Apps** → তোমার **Web app**-এর ⋮ menu → **Manage debug tokens**।
4. নিজের browser-এর token register করো। Token-টি private রাখো; source/GitHub-এ দিও না।
5. Chrome app refresh করে login ও AI প্রশ্ন আবার পাঠাও।

Local debug-এর জন্য reCAPTCHA-র allowed domains-এ `localhost` যোগ করার দরকার নেই; debug token ব্যবহার করো। যদি login-এ unauthorized-domain error আসে, Authentication → Settings → Authorized domains-এ `localhost` অনুমোদিত আছে কি না দেখো—এটি আলাদা setting।

## ৪. Live Firebase Hosting-এর জন্য Web App Check

1. Firebase Console → **Security → App Check → Apps** → তোমার Web app → **Register**।
2. এই code-এর সঙ্গে মেলাতে **reCAPTCHA v3** provider বেছে নাও। Console-এর নির্দেশনা অনুযায়ী reCAPTCHA v3 key pair তৈরি করো।
3. reCAPTCHA-র allowed domains-এ তোমার প্রকৃত Hosting domain দাও, যেমন `shawpno.web.app` ও `shawpno.firebaseapp.com`; custom domain থাকলে সেটিও দাও।
4. reCAPTCHA **secret key** শুধু Firebase Console-এর provider setup-এ দেবে। Source code বা JSON config-এ দেবে না।
5. **Public site key** নিচের config file-এ দাও। Provider type অবশ্যই v3 হবে; Enterprise key দিলে code-এর `ReCaptchaV3Provider`-ও Enterprise provider-এ বদলাতে হবে।
6. AI Logic-এর App Check protection চালু রাখো। Console-এর API settings-এ per-user request limit নিজের প্রয়োজন অনুযায়ী কমিয়ে রাখতে পারো।

Git Bash-এ:

```bash
cp ai_config.example.json ai_config.json
```

VS Code-এ `ai_config.json` খোলো। `PASTE_PUBLIC_RECAPTCHA_V3_SITE_KEY_HERE`-এর জায়গায় **site key** দাও। `GEMINI_MODEL` আপাতত যেমন আছে রাখো।

তারপর একই project folder থেকে:

```bash
flutter build web --release --dart-define-from-file=ai_config.json
npm install -g firebase-tools
firebase login
firebase deploy --only hosting --project shawpno
```

Command-এর শেষের Hosting URL খোলো। `firebase.json`-এ `build/web` ও single-page navigation rewrite দেওয়া আছে। Cloud Functions বা Django deploy এই Gemini feature-এর জন্য প্রয়োজন নেই। `firebase init` দিয়ে existing configuration overwrite করতে হবে না।

**Release build-এ site key বাদ দিলে shopping app খুলবে, কিন্তু Gemini chat setup error দেখাবে।** Config বদলালে আবার build ও deploy করতে হবে। `ai_config.json` Git থেকে বাদ রাখা আছে; এটি deployment config, environment secret রাখার জায়গা নয়।

## ৫. Android

Debug: `flutter run` করে Android app চালাও। Console/logcat-এর App Check debug token Firebase Console-এর **Android app**-এর Manage debug tokens-এ register করো। Web ও Android token আলাদা।

Release: Firebase App Check-এ Android app-এর জন্য **Play Integrity** register করো; release signing certificate SHA-256 ও Play Integrity setup মিলতে হবে। Release code Play Integrity-ই ব্যবহার করে। Android camera, device attestation ও actual live Gemini তোমার device/project-এ যাচাই করতে হবে।

## ৬. কী কী করা যাবে

- বাংলা / Banglish / English-এ ingredient, meal idea, substitution ও shopping প্রশ্ন।
- আগের তিনটি সফল প্রশ্ন-উত্তর ধরে follow-up; **Start over** দিলে history মুছবে। History শুধু এই screen-এর memory-তে থাকে।
- প্রতিটি প্রশ্নে বর্তমান catalogue ও কার্যকর discounted price Gemini-তে পাঠানো হয়। Profile, order, address বা payment data code থেকে পাঠানো হয় না। তোমার লেখা প্রশ্নও Google-এর AI service-এ যায়—তাই ব্যক্তিগত তথ্য লিখো না।
- Gemini-এর product IDs app-এর catalogue-এর সঙ্গে যাচাই করে live product cards দেখানো হয়। Unknown/duplicate IDs বাদ যায়। Product card ও cart-এর দাম/stock-ই যাচাই করবে; AI-এর লেখা ভুল হতে পারে।
- Gemini নিজে cart-এ add, payment বা order করতে পারে না। User-কে product/cart control চাপতে হয়।
- Exact Product ID/barcode ও quick buttons Gemini ছাড়াই চলে। Network/quota/setup error হলে **Catalogue search (Gemini noy)** লেখা fallback দেখাবে।
- 1500-character input limit, একসঙ্গে একটি প্রশ্ন, 35-second timeout ও bounded history আছে। এগুলো free quota সংরক্ষণে সাহায্য করে; unlimited usage দেয় না।

প্রশ্নের উদাহরণ:

> Khichuri ranna korte ki ki lagbe?
>
> এবার vegetarian option বলো।
>
> Suggest some breakfast ingredients from this store.

## ৭. সমস্যা হলে

| যা দেখাবে | কী দেখবে |
| --- | --- |
| AI Logic/provider error | App-এর Firebase project এবং AI Logic enable করা project একই কি না |
| App Check / 401 / 403 | Web/Android-এর সঠিক app-এ token/provider register হয়েছে কি না; live domain ও site key ঠিক কি না |
| Free quota/rate limit | কিছুক্ষণ পরে retry; Console-এ usage/limit দেখো। Billing ছাড়াই Spark-এ থাকতে পারো |
| Model not found / unsupported | AI Logic model list থেকে free text model বেছে `GEMINI_MODEL` বদলে rebuild করো |
| Setup baki / site key | `ai_config.json`-এ public site key দিয়ে release build হয়েছে কি না |
| No pubspec.yaml | Terminal-টি `Bazar_Sodai_Gemini_v5` folder-এ নাও |

Code edit: `lib/services/gemini_chat.dart` (prompt, schema, request/history), `lib/services/ai_setup.dart` (model/App Check), `lib/services/assistant.dart` (catalogue integration), `lib/screens/customer/assistant_screen.dart` (chat UI)।

যাচাই করার command:

```bash
flutter analyze
flutter test --concurrency=1
```

Tests fake AI gateway ব্যবহার করে; real account, key বা live Gemini request লাগে না। Live service পরীক্ষা সফল হতে হলে তোমার Console setup শেষ করতে হবে।

Official references, checked 8 December 2026:

- https://firebase.google.com/docs/ai-logic/get-started?platform=flutter
- https://firebase.google.com/docs/ai-logic/pricing
- https://firebase.google.com/docs/ai-logic/models
- https://firebase.google.com/docs/ai-logic/app-check
- https://firebase.google.com/docs/app-check/flutter/default-providers
