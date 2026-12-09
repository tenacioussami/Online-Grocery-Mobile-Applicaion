import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwapno_app/core/language.dart';
import 'package:shwapno_app/core/pricing.dart';
import 'package:shwapno_app/models/models.dart';
import 'package:shwapno_app/services/media.dart';
import 'package:shwapno_app/ui_preview.dart';
import 'package:shwapno_app/services/seed_data.dart';
import 'package:shwapno_app/widgets/media_widgets.dart';
import 'package:shwapno_app/state/favorites.dart';

void main() {
  setUpAll(() async {
    final fonts = FontLoader('NotoSansBengali');
    fonts.addFont(rootBundle.load('assets/fonts/NotoSansBengali.ttf'));
    await fonts.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  test(
      'all 40 catalogue identities resolve to existing decodable bundled photos',
      () {
    final products = seedProducts();
    expect(products.length, 40);
    for (final product in products) {
      final asset = productAsset(product);
      expect(asset, isNotEmpty, reason: product.fullName);
      final file = File(asset);
      expect(file.existsSync(), isTrue, reason: asset);
      final image = img.decodeImage(file.readAsBytesSync());
      expect(image, isNotNull, reason: product.fullName);
      expect(image!.width, greaterThanOrEqualTo(80));
    }
    final custom = Product(
        id: 'P1001',
        brand: 'Different Brand',
        name: 'Different Product',
        unit: '1 kg',
        cat: 'veg',
        price: 100,
        barcode: '4006381333931');
    expect(productAsset(custom),
        isEmpty); // Editing a SKU must never show an unrelated old photograph.
  });
  test('saved products persist separately for each account', () async {
    SharedPreferences.setMockInitialValues({});
    final owner = SavedProducts.forUser('test-owner');
    final other = SavedProducts.forUser('test-other');
    await owner.toggle('P1001');
    expect(owner.contains('P1001'), isTrue);
    expect(other.contains('P1001'), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('saved_products_test-owner'), contains('P1001'));
    await owner.toggle('P1001');
    expect(owner.contains('P1001'), isFalse);
  });

  final now = DateTime(2026, 12, 4, 12);
  Product product(String id, String category, {int? sale}) => Product(
        id: id,
        name: id,
        cat: category,
        barcode: '4006381333931',
        price: 100,
        disc: sale,
      );
  Offer offer({
    String scope = 'all',
    List<String> cats = const [],
    List<String> pids = const [],
    int pct = 20,
    bool active = true,
    DateTime? start,
    DateTime? end,
  }) =>
      Offer(
        id: 'offer',
        title: 'Winter offer',
        scope: scope,
        cats: cats,
        pids: pids,
        pct: pct,
        active: active,
        start: start ?? now,
        end: end ?? now.add(const Duration(hours: 1)),
      );

  test('product offers only change the selected products', () {
    final campaign = offer(scope: 'pick', pids: ['P1', 'P3']);
    expect(effectivePrice(product('P1', 'veg'), [campaign], at: now), 80);
    expect(effectivePrice(product('P3', 'rice'), [campaign], at: now), 80);
    expect(effectivePrice(product('P2', 'veg'), [campaign], at: now), 100);
  });
  test('one or multiple category discounts exclude other categories', () {
    final campaign = offer(scope: 'cat', cats: ['veg', 'dairy']);
    for (final cat in ['veg', 'dairy']) {
      expect(effectivePrice(product('P1', cat), [campaign], at: now), 80);
    }
    expect(effectivePrice(product('P1', 'rice'), [campaign], at: now), 100);
    expect(
      effectivePrice(
          product('P1', 'dairy'),
          [
            offer(scope: 'cat', cats: ['veg']),
          ],
          at: now),
      100,
    );
  });
  test('scheduled, expired and disabled promotions never reduce a price', () {
    final p = product('P1', 'veg');
    expect(
      effectivePrice(
          p,
          [
            offer(start: now.add(const Duration(seconds: 1))),
          ],
          at: now),
      100,
    );
    expect(
      effectivePrice(p, [offer()], at: now.add(const Duration(hours: 1))),
      100,
    );
    expect(effectivePrice(p, [offer(active: false)], at: now), 100);
    expect(effectivePrice(p, [offer()], at: now), 80); // start is inclusive
  });
  test(
    'overlapping offers do not stack and preserve a better product sale',
    () {
      expect(
        effectivePrice(
            product('P1', 'veg'),
            [
              offer(),
              offer(pct: 30),
            ],
            at: now),
        70,
      );
      expect(
        effectivePrice(
            product('P1', 'veg', sale: 60),
            [
              offer(pct: 30),
            ],
            at: now),
        60,
      );
      expect(
        effectivePrice(product('P1', 'veg'), [offer(pct: 120)], at: now),
        100,
      );
    },
  );
  test('old product and offer documents remain readable', () {
    final p = Product.fromMap('P1', {
      'name': 'Tomato',
      'cat': 'veg',
      'price': 60,
    });
    expect(p.imageVersion, 0);
    expect(p.nameBn, '');
    expect(p.imageUrl, '');
    final o = Offer.fromMap('old', {'title': 'Old offer', 'pct': 10});
    expect(o.showOnHome, true);
    expect(o.occasion, 'Special Offer');
    expect(o.bannerVersion, 0);
  });
  test('new product and campaign fields survive a database round trip', () {
    final p = Product(
      id: 'P9',
      name: 'Tomato',
      nameBn: 'টমেটো',
      cat: 'veg',
      barcode: '4006381333931',
      price: 60,
      imageVersion: 12,
      imageUrl: 'https://example.com/t.jpg',
    );
    final copy = Product.fromMap(p.id, p.toMap());
    expect(copy.nameBn, 'টমেটো');
    expect(copy.imageVersion, 12);
    expect(copy.imageUrl, p.imageUrl);
    final o = Offer(
      id: 'eid',
      title: 'Eid',
      titleBn: 'ঈদ',
      occasion: 'Eid',
      occasionBn: 'ঈদ',
      scope: 'cat',
      cats: ['veg', 'rice'],
      pct: 20,
      start: now,
      end: now.add(const Duration(hours: 1)),
      showOnHome: false,
      notifyCustomers: false,
      bannerVersion: 15,
    );
    final copied = Offer.fromMap(o.id, o.toMap());
    expect(copied.titleBn, 'ঈদ');
    expect(copied.cats, ['veg', 'rice']);
    expect(copied.showOnHome, false);
    expect(copied.notifyCustomers, false);
    expect(copied.bannerVersion, 15);
  });
  test('photos are resized, encoded and bounded before a Firestore write', () {
    final original = img.Image(width: 2200, height: 1100);
    img.fill(original, color: img.ColorRgb8(80, 160, 50));
    final bytes = compressPhoto(Uint8List.fromList(img.encodePng(original)));
    final decoded = img.decodeJpg(bytes)!;
    expect(decoded.width, lessThanOrEqualTo(960));
    expect(bytes.length, lessThanOrEqualTo(MediaService.maxBytes));
    expect(
      (MediaService.data(bytes)['data'] as String).length,
      lessThanOrEqualTo(MediaService.maxEncodedLength),
    );
    expect(() => compressPhoto(Uint8List.fromList([1, 2, 3])), throwsException);
  });
  test(
    'language preference persists and preserves scanner identifiers',
    () async {
      SharedPreferences.setMockInitialValues({});
      final lang = AppLanguage();
      await lang.setBangla(true);
      final restored = AppLanguage();
      await restored.load();
      expect(restored.isBangla, true);
      expect(restored.text('Home'), 'হোম');
      expect(restored.text('P1041'), 'P1041');
      expect(restored.text('01712345678'), '01712345678');
      expect(restored.digits(120), '১২০');
      await restored.setBangla(false);
      expect(restored.text('Home'), 'Home');
    },
  );
  test(
    'offer form rejects empty targets, invalid discounts and reversed times',
    () {
      final future = DateTime.now().add(const Duration(days: 1));
      final valid = Offer(
        id: '',
        title: 'Year End',
        occasion: 'Year End',
        scope: 'all',
        pct: 20,
        start: future,
        end: future.add(const Duration(hours: 1)),
      );
      expect(validateOffer(valid), isNull);
      expect(
        validateOffer(
          Offer(
            id: '',
            title: 'Year End',
            scope: 'pick',
            pct: 20,
            start: future,
            end: future.add(const Duration(hours: 1)),
          ),
        ),
        isNotNull,
      );
      expect(
        validateOffer(
          Offer(
            id: '',
            title: 'Year End',
            scope: 'cat',
            pct: 20,
            start: future,
            end: future.add(const Duration(hours: 1)),
          ),
        ),
        isNotNull,
      );
      expect(
        validateOffer(
          Offer(
            id: '',
            title: 'Year End',
            scope: 'all',
            pct: 0,
            start: future,
            end: future.add(const Duration(hours: 1)),
          ),
        ),
        isNotNull,
      );
      expect(
        validateOffer(
          Offer(
            id: '',
            title: 'Year End',
            scope: 'all',
            pct: 20,
            start: future,
            end: future.subtract(const Duration(hours: 1)),
          ),
        ),
        isNotNull,
      );
    },
  );
  testWidgets(
    'customer home and offer studio fit a small phone in both languages',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final bangla in [false, true]) {
        await AppLanguage.instance.setBangla(bangla);
        final captureKey = GlobalKey();
        await tester.pumpWidget(
            RepaintBoundary(key: captureKey, child: const OfflinePreview()));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(find.text(bangla ? '২০% ছাড়' : 'Save 20%'), findsWidgets);
        if (const bool.fromEnvironment('CAPTURE_UI')) {
          await tester.runAsync(() async {
            final boundary = captureKey.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final folder = Directory('build/ui_preview');
            folder.createSync(recursive: true);
            File('${folder.path}/customer_${bangla ? 'bn' : 'en'}.png')
                .writeAsBytesSync(data!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.text(bangla ? 'অফার স্টুডিও' : 'Offer studio').last,
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView).first, const Offset(0, -1300));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
      await AppLanguage.instance.setBangla(false);
    },
  );
  testWidgets('export actual app previews with local photographs',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final mode in ['customer_en', 'customer_bn', 'admin_en']) {
      await AppLanguage.instance.setBangla(mode == 'customer_bn');
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: OfflinePreview(
              showControls: false, initialAdmin: mode == 'admin_en')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        final context = key.currentContext!;
        for (final product in seedProducts()) {
          await precacheImage(AssetImage(productAsset(product)), context);
        }
        await precacheImage(
            const AssetImage('assets/images/offer_basket.png'), context);
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final folder = Directory('docs/previews');
        folder.createSync(recursive: true);
        File('${folder.path}/$mode.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox());
    }
    await AppLanguage.instance.setBangla(false);
  }, skip: !const bool.fromEnvironment('CAPTURE_UI'));
}
