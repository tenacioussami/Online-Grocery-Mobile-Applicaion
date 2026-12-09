# Shwapno Smart Shopping – Flutter + Firebase (two-phone live demo)

**Phone 1 = Admin (+ rider)** · **Phone 2 = Customer**. Both phones use the same Firebase database, so an order, status change, offer, refund or message on one phone shows up on the other within about a second.

| Teacher requirement | Where it is in the app |
|---|---|
| Two phones, admin + customer | Log in as `admin@shwapno.com` on phone 1; register a customer on phone 2 |
| Real-time delivery tracking | Admin order → **Start live GPS** (real phone GPS) or **Simulate drive**; the customer sees the rider move on the map with distance and ETA |
| Random OTP | Secure random 6-digit codes for registration, bKash/Nagad and delivery handover. They are stored in Firestore, expire after 5 minutes and allow at most 3 tries |
| Validation in our system | Unique phone check in the database, name/email/BD-phone/password rules, live stock check in a transaction, card Luhn check, OTP check, and the delivery code checked by SHA-256 hash |
| Dhamaka offer | Admin → More → Dhamaka offers: % off for all products, categories or picked products. Includes a live countdown and alerts every customer |
| Scanner works | Customer **Scan** tab: real camera via Google ML Kit, plus scan from a photo and typed entry |
| Product ID + barcode | Every product has a Product ID (P1001…) and its own **EAN-13 barcode**, generated automatically. See **Barcode labels** |
| Purchase behaviour / history | Customer → Account → insights. Admin → Customers shows the segment, favourite category, top products and full history |
| Discount and promotional messages | Price-drop message to past buyers, back-in-stock alert, Dhamaka alert, admin promotional broadcast, and personal messages |
| Points | 1 point per ৳100 when the order is delivered. Redeem up to 10% at checkout (1 point = ৳1) |
| AI assistant | "Ki ki product ase?" → category → product → **price, Product ID, barcode, stock** (tap options or type) |

---

## 1. Install the tools (one time)

1. **Flutter SDK**: https://docs.flutter.dev/get-started/install (Windows → Android). Run `flutter doctor` until Android shows ✔.
2. **Android Studio**, for the Android SDK. Open it once and accept the licences with `flutter doctor --android-licenses`.
3. **VS Code** with the *Flutter* extension.
4. **Node.js LTS**: https://nodejs.org. This is needed for the Firebase CLI.

## 2. Create the Flutter project files

Unzip this folder, open it in VS Code, then open **Terminal → New Terminal** and run:

```bash
flutter create . --platforms=android --org com.shwapno
flutter pub get
dart run tool/setup_android.dart
```

`flutter create .` only adds the missing `android/` folder and keeps the code in `lib/`.
`setup_android.dart` does three things: it sets minSdk 24 (needed by Firebase and the scanner), adds the Camera, Location and Internet permissions, and names the app "Shwapno".

## 3. Create the Firebase project (free Spark plan, no card)

Go to https://console.firebase.google.com, choose **Add project**, enter a name such as `shwapno-demo`, and click Create.

1. Go to **Build → Authentication → Get started → Sign-in method**. Set **Email/Password** to **Enable** and save.
2. Go to **Build → Firestore Database → Create database**. Pick location `asia-south1 (Mumbai)` and **production mode**.
3. In Firestore, open the **Rules** tab. Delete everything, paste the whole content of `firestore.rules` from this folder, and click **Publish**.

## 4. Connect the app to your Firebase project

Run these in the VS Code terminal:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

In `flutterfire configure`, choose your project, then select **android** only. This creates `lib/firebase_options.dart` and `android/app/google-services.json` automatically.

> Windows: if you see *"flutterfire is not recognized"*, add `%LOCALAPPDATA%\Pub\Cache\bin` to your PATH, then reopen VS Code.

## 5. Run on two phones

On each phone, turn on Developer options and USB debugging, then connect it with a USB cable. Then run:

```bash
flutter run
```

To install on both phones without a cable, build an APK:

```bash
flutter build apk --release
```

Copy `build/app/outputs/flutter-apk/app-release.apk` to both phones and install it.

## 6. Demo script (about 5 minutes)

1. **Phone 1 (Admin).** Tap *Create a new account* and register with email **admin@shwapno.com** (any phone number and password). It becomes admin automatically.
   - On the Dashboard, tap **Load demo catalogue**. This adds 40 products, each with a Product ID and barcode.
2. **Phone 2 (Customer).** Register with your own email and number.
   - An **SMS-style OTP** appears. Enter it to verify (wrong code = rejected, after 3 tries = blocked).
   - Phone 1 gets a "New customer registered" alert.
3. **Scanner.** On phone 1 open **More → Barcode labels**, tap a product, and you get a big barcode. On phone 2 tap **Scan** and point the camera at it. The product opens with price, stock, Product ID and barcode.
4. **AI assistant.** On phone 2, tap the ✨ icon, then *Ki ki product ase?* → *Rice & Grains* → a product. You get price, Product ID, barcode and stock, plus **Add to Cart**.
5. **Dhamaka.** On phone 1 go to **More → Dhamaka offers → New Dhamaka**, set 20% for 1 hour, and start it. Phone 2 instantly shows a pop-up, a red banner with a countdown, and the new prices.
6. **Order.** On phone 2, go Cart → Checkout → add an address. Tap **Use my current GPS location** for real tracking. Pay with bKash (demo), using the OTP and any 4–5 digit PIN.
   - Phone 1 gets a **New order** pop-up and badge.
7. **Status updates.** On phone 1 open the order and tap **Confirm**, then **Packed**, then **Send out for delivery**. Phone 2 updates live after each tap and shows a **6-digit delivery code**.
8. **Live tracking.** On phone 1 tap **Start live GPS** and walk outside, or tap **Simulate drive** indoors. Phone 2 → Order → **Open full-screen tracking**: the rider icon moves, with the distance and ETA.
9. **Handover.** Phone 2 reads the code to phone 1. Phone 1 types it and taps **Verify code & mark delivered**. A wrong code is rejected. Phone 2 receives points.
10. **Refund.** Phone 2 → Order → **Request a refund**. Phone 1 → Refunds → **Approve**, then **Processing**, then **Completed** (it asks you to confirm the money was really sent). Phone 2 sees each step.
11. **Behaviour and messages.** Phone 1 → More → Customers → the customer shows segment, favourite category, history and a **Send personal discount message** button.
    - Lowering a product's price sends a **price-drop** message to everyone who bought it before.

## 7. What is real and what is demo (say this honestly in the viva)

- **Real:**
  - Firebase login and password-reset email.
  - Live Firestore sync between the phones.
  - Camera barcode scanning and generated EAN-13 barcodes.
  - Phone GPS tracking.
  - Stock transactions, OTP generation and checking, points, offers, refunds workflow.
- **Demo:**
  - **Payments.** bKash, Nagad and Card are simulated, so no money moves. SSLCommerz sandbox needs a backend server and can be added later.
  - **SMS.** OTP codes are random and checked in Firestore, but shown as an in-app SMS banner, because real SMS needs a paid gateway.
  - **Notifications.** They appear instantly while the app is open, as a pop-up and in the bell list. Push notifications while the app is closed need Firebase Cloud Functions, which requires the paid Blaze plan.
  - **Prices.** The 40 products are sample data; admin can edit every price and stock level.

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| App shows "Firebase setup needed" | Run `flutterfire configure` (step 4), then `flutter run` again |
| "Permission denied by Firestore rules" | Paste `firestore.rules` into Firestore → Rules and click **Publish** |
| "Email/Password sign-in is OFF" | Firebase → Authentication → Sign-in method → enable Email/Password |
| Build error about minSdk | Run `dart run tool/setup_android.dart` again, or set `minSdk = 24` in `android/app/build.gradle.kts` |
| Build error asks for a newer `ndkVersion` | Copy the exact line from the error into `android/app/build.gradle.kts` inside `android { }` |
| Version conflict on `flutter pub get` | Run `flutter upgrade`, then `flutter pub upgrade --major-versions` |
| Scanner is black | Allow the Camera permission (Phone Settings → Apps → Shwapno). Or use the photo button or type the code |
| Map is grey | The map needs internet (OpenStreetMap tiles) |
| GPS does not move indoors | Use **Simulate drive**, or go outside |
| Want a different admin email | Change it in `lib/core/config.dart` **and** in `firestore.rules`, then re-publish the rules |

## 9. Code map

```
lib/
  main.dart                 app start, providers, live pop-up banners, login gate
  core/                     config (fees, branches, areas), utils (EAN-13, OTP, validators), theme
  models/models.dart        Product, Offer, AppUser, Address, AppOrder, Refund, AppNote, insights
  services/repo.dart        ALL Firestore logic: order transaction, status flow, OTP, refunds, offers, barcodes
  services/auth_service.dart  register / login (email or phone) / reset / change password
  services/tracking.dart    rider GPS + simulated drive (writes rider position into the order)
  services/assistant.dart   AI assistant answers from live product data
  state/                    Session, Catalog (prices + offers), Cart, NoteCenter, AdminData
  screens/customer/         home, shop, product, scanner, cart, checkout, payment, orders, tracking, refunds, account, assistant
  screens/admin/            dashboard, orders + rider + handover, products + barcodes, offers, promotions, refunds, customers
firestore.rules             security rules (customers cannot change prices, roles or give themselves points)
tool/setup_android.dart     one-time Android setup
```

Firestore collections: `users, phones, products, offers, carts, orders, refunds, notifications, otps`. No indexes are needed.
