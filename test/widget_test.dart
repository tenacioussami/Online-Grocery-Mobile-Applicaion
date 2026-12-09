import 'package:flutter_test/flutter_test.dart';
import 'package:shwapno_app/core/utils.dart';
import 'package:shwapno_app/services/seed_data.dart';

void main() {
  test(
    'every seed product has a valid, unique EAN-13 barcode and Product ID',
    () {
      final list = seedProducts();
      expect(list.length, 40);
      expect(list.every((p) => isEan13(p.barcode)), isTrue);
      expect(list.map((p) => p.barcode).toSet().length, list.length);
      expect(list.map((p) => p.id).toSet().length, list.length);
    },
  );

  test('EAN-13 check digit', () {
    expect(ean13('400638133393'), '4006381333931');
    expect(isEan13('4006381333931'), isTrue);
    expect(isEan13('4006381333932'), isFalse);
  });

  test('validators', () {
    expect(luhn('4242 4242 4242 4242'), isTrue);
    expect(luhn('4242 4242 4242 4241'), isFalse);
    expect(phoneRe.hasMatch(cleanPhone('+8801712345678')), isTrue);
    expect(phoneRe.hasMatch(cleanPhone('01212345678')), isFalse);
    expect(money(1234567), '৳1,234,567');
    expect(randomDigits(6).length, 6);
  });
}
