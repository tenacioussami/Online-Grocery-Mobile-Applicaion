# Bazar-Sodai v5 — Gemini AI + ৪০টি product photo

**Gemini AI setup-এর জন্য আগে `GEMINI_SETUP_BN.md` পড়ো। এই version-এ app-এর নাম Bazar-Sodai।**

এটি সম্পূর্ণ merged project। আগের upload করা project-এর Android/Web setup ও Firebase configuration-এর সঙ্গে নতুন UI এবং সব upgrade মিলিয়ে দেওয়া আছে। **আলাদা করে কোনো file copy/replace করতে হবে না।**

## এই ভার্সনে কী নতুন

Reference ছবির কাছাকাছি compact UI, সাদা background, coral offer banner, আসল transparent basket photo, photographic category row, ছোট product card, সবুজ + button, পছন্দের product save করার heart ও scanner navigation।

**Catalogue-এর ৪০টি product-এর ছবিই app-এর সঙ্গে রাখা আছে।** পুরোনো database-এর brand/name/unit মিললেই local photo দেখা যাবে। Database reset বা demo catalogue reload করতে হবে না। Admin upload করা ছবি বা URL অগ্রাধিকার পাবে। নতুন custom product-এর ছবি admin নিজে দিতে পারবেন।

কিছু ছবি representative এবং packaging/pack size আলাদা হতে পারে; বিশেষ করে MUM bottle-এর reference photo 500ml, sample SKU আগের মতো 1.5L। কোনো product-এর AI-generated ছবি ব্যবহার করা হয়নি। সম্পূর্ণ source list `ASSET_CREDITS.md` ও `assets/products/manifest.json`-এ আছে।

Admin-এর নিচের navigation-এ **Offers** যোগ হয়েছে; আগের **Refunds** আছে More menu এবং Dashboard-এ। **Account → Saved products**-এ heart দিয়ে রাখা product দেখা যাবে।

Customer-এর coral discount banner দেখাতে Admin → Offers → New offer থেকে একটি active campaign তৈরি করুন। শুধু UI preview-তে example offer আগে থেকে আছে; real app-এ কোনো discount নিজে থেকে চালু করা হয়নি।

## সরাসরি চালাও

1. ZIP-টি নতুন জায়গায় Extract করো। পুরোনো folder overwrite করতে হবে না।
2. VS Code → File → Open Folder → `Bazar_Sodai_Gemini_v5` folder খোলো। এই folder-এর ভেতরেই `pubspec.yaml`, `lib`, `android` ও `assets` আছে।
3. Terminal → New Terminal খুলে চালাও:

```sh
flutter pub get
flutter run
```

Android ফোনে Developer options → USB debugging ON করে USB connect করো এবং ফোনের permission Allow করো। `flutter devices` দিয়ে ফোন দেখা যাবে।

Chrome-এ পুরো app:

```sh
flutter run -d chrome
```

Firebase ছাড়া sample UI:

```sh
flutter run -d chrome -t lib/ui_preview.dart
```

Windows-এ `RUN_WINDOWS.bat` double-click করেও dependencies install এবং full app run করা যায়। VS Code-এ F5 → “Bazar-Sodai — Full app” বাছাই করা যায়। Flutter SDK ও Flutter extension আগে থেকে installed থাকতে হবে।

## Firebase Rules একবার Publish করো

তোমার upload করা আগের `lib/firebase_options.dart`, `android/app/google-services.json` ও `firebase.json` ইতোমধ্যে রাখা আছে। নতুন Firebase project বা আবার configuration copy করতে হবে না। এটি upload করা ZIP-এর Firebase project-ই ব্যবহার করবে।

Firebase Console → Firestore Database → Rules-এ এই folder-এর নতুন **`firestore.rules`** paste করে Publish করো। Product photo save করার জন্য নতুন `/media/{id}` rule দরকার। নিজের admin email বদলে থাকলে rules এবং `lib/core/config.dart`-এর তালিকা মিলিয়ে নাও।

**পুরোনো database delete করবে না; upgrade করতে “Reload demo catalogue” চাপবে না।** আগের users, products, orders ও offers ব্যবহার হবে। এই ZIP source project; live database export নয়।

## Admin: ছবি দিয়ে পণ্য যোগ করা

Admin → Products → Add product / একটি product খুলুন।

- Product photo → Gallery অথবা Android-এ Camera দিয়ে ছবি দিন।
- চাইলে HTTPS image link ব্যবহার করুন।
- English name-এর পাশে বাংলা নাম ও বাংলা বিবরণও দিতে পারবেন।
- ছবি, দাম, stock ও barcode একসঙ্গে save করুন। Product card, product details, cart এবং admin list-এ ছবিটি দেখা যাবে।
- Remove চাপলে আপনার custom photo/link সরবে; sample product-এ bundled sample ছবি fallback হিসেবে থাকতে পারে।

Photo প্রথমে JPEG-তে compress ও resize হয়, সর্বোচ্চ 220 KiB। আলাদা Firestore `media/product_PRODUCT_ID` document-এ যায়; catalogue document শুধু image version রাখে। ফলে catalogue-এর প্রতিটি realtime update-এ photo bytes আবার download হয় না। ছবি ও product একই batch-এ save হয়। এই ব্যবস্থা Firebase Storage bucket ছাড়াই চলে এবং Spark plan-এর Firestore quota ব্যবহার করে; এটি সীমাহীন free storage নয়। বড় catalogue-এর production ব্যবহারে dedicated image hosting বিবেচনা করুন। Gallery থেকে unsupported ছবি দিলে JPEG/PNG/WebP বেছে নিন।

## Admin: উপলক্ষ অনুযায়ী offer তৈরি করা

Admin → More → Offer studio (অথবা Dashboard-এর Dhamaka offer) → New offer।

1. English title এবং বাংলা title লিখুন।
2. Occasion থেকে Year End, Eid, Ramadan, Pohela Boishakh, Weekend, Anniversary বা Winter Sale বাছাই করুন। Other দিয়ে নিজের উপলক্ষ লিখতে পারবেন। উপলক্ষের বাংলা লেখাও দেওয়া যায়।
3. 1–90% discount দিন।
4. Applies to:
   - All products: পুরো catalogue।
   - Categories: একটি অথবা একাধিক category বাছাই করুন।
   - Selected products: search করে একটি অথবা একাধিক product বাছাই করুন। Search বদলালেও selection থাকবে; selected chip থেকে বাদ দেওয়া যায়।
5. এখনই চালু করুন অথবা future start date/time দিন। শেষের সময় শুরুর পরে হতে হবে। সময় ফোনের local timezone-এ দেখানো হয়; বাংলাদেশে দুই ফোনের timezone Dhaka ও automatic time রাখুন।
6. Campaign banner-এ ছবি দিন অথবা HTTPS link ব্যবহার করুন।
7. Show on home দিলে customer-এর banner carousel-এ দেখা যাবে। এটি বন্ধ করলেও eligible product-এর discount থাকবে। Enable offer বন্ধ করলে discount বন্ধ হয়।
8. Notify customers দিলে publish/save করার সময় in-app notification যাবে। Edit করার সময় এটি default off, তাই সাধারণ edit-এ বারবার alert যাবে না।
9. Preview দেখে Publish offer / Save changes দিন। Existing offer Edit করা এবং End offer দিয়ে আগে বন্ধ করা যায়।

Scheduled offer-এর notification save করার সময় schedule জানায়; নির্দিষ্ট start time-এ নতুন background push পাঠানোর scheduler যোগ করা হয়নি। Customer app খোলা থাকলে start/end boundary-র পর প্রায় এক সেকেন্ডের মধ্যে দাম ও banner পুনরায় হিসাব হয়। App বন্ধ থাকলেও date/time condition অনুযায়ী পুনরায় খোলার সময় সঠিক অবস্থা দেখায়।

## Customer-এর পরিবর্তন

- সবুজ/হলুদ brand, coral offer banner, রঙিন category, bundled grocery photos, product cards, points ও AI strip।
- Home-এর EN / বাংলা switch এবং Account ও অন্যান্য প্রধান page-এর language control। পছন্দটি ফোনে save থাকে।
- Product এবং offer-এর admin দেওয়া বাংলা নাম ব্যবহার হয়; বাংলা নাম না থাকলে মূল নাম বা পরিচিত sample নামের অনুবাদ দেখা যায়। User-এর নিজের লেখা নাম, ঠিকানা, description এবং পুরোনো free-text notification নিজে থেকে অনুবাদ করা হয় না।
- Banner-এ tap করলে সেই offer-এর product-গুলো খুলবে। একাধিক visible offer carousel-এ থাকবে।
- একাধিক offer যোগ করে অসঙ্গত discount নয়: product-এর sale price ও eligible live offer-গুলোর মধ্যে সর্বনিম্ন দাম নেওয়া হয়। আগের integer taka rounding রাখা হয়েছে।
- Product ID, barcode, OTP ও mobile number মূল digits-এ রাখা হয়েছে, যাতে scan/entry-তে সমস্যা না হয়।

## Firebase ছাড়াই শুধু UI দেখা

নিচের entry point সম্পূর্ণ আলাদা sample preview; এটি Firebase initialize বা database write করে না:

```sh
flutter run -t lib/ui_preview.dart
```

নিচের Offer studio button দিয়ে customer home ও admin form preview বদলানো যায়। এটি offline visual preview; preview-তে order, address edit বা offer publish করবেন না। আসল ব্যবহারে default `flutter run` দিন।

## Verification

```sh
flutter analyze
flutter test
flutter build web
```

এই upgrade-এ targeted tests আছে: specific product, single/multiple category, schedule boundaries, ended/disabled offer, overlapping offer, lower sale price, old document compatibility, photo compression, language persistence এবং ছোট ফোনে bilingual layout। আসল Android camera/gallery ও দুই ফোনের Firebase sync আপনার existing Firebase project/device-এ শেষবার যাচাই করুন।

Payment এবং SMS-এর আগের demo সীমাবদ্ধতা বদলানো হয়নি; মূল README-তে বিস্তারিত আছে।
