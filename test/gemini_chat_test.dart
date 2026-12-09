import 'dart:async';
import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shwapno_app/models/models.dart';
import 'package:shwapno_app/services/assistant.dart';
import 'package:shwapno_app/services/gemini_chat.dart';
import 'package:shwapno_app/state/cart.dart';
import 'package:shwapno_app/state/catalog.dart';

class FakeGateway implements AiGateway {
  final prompts = <Map<String, dynamic>>[];
  Future<String> Function()? respond;
  @override
  Future<String> generate(String prompt) async {
    prompts.add(jsonDecode(prompt) as Map<String, dynamic>);
    return respond == null
        ? '{"message":"Try these ingredients.","productIds":["P1","fake","P1"]}'
        : respond!();
  }
}

void main() {
  final rows = <Map<String, Object>>[
    {'id': 'P1', 'priceBdt': 100, 'stock': 4},
  ];

  test('structured reply validates IDs, deduplicates and caps suggestions', () {
    final ids = List.generate(10, (i) => 'P$i');
    final parsed = AiReply.parse(
      jsonEncode({
        'message': 'Ingredients',
        'productIds': ['unknown', 42, 'P0', ...ids],
      }),
      ids.toSet(),
    );
    expect(parsed.productIds, ids.take(6).toList());
    for (final raw in ['[]', '{"message":"","productIds":[]}', 'bad json']) {
      expect(() => AiReply.parse(raw, {}), throwsFormatException);
    }
  });

  test('follow-ups include bounded history and refreshed catalogue', () async {
    final gateway = FakeGateway();
    final chat = GeminiChat(gateway: gateway);
    for (var i = 0; i < 6; i++) {
      await chat.ask('question $i', [
        {'id': 'P1', 'priceBdt': 100 + i, 'stock': 4 - i},
      ]);
    }
    expect(gateway.prompts.first['conversation'], isEmpty);
    final last = gateway.prompts.last;
    expect(last['conversation'], hasLength(6));
    expect((last['catalogue'] as List).single['priceBdt'], 105);
    expect((last['conversation'] as List).first['text'], 'question 2');
    chat.reset();
    await chat.ask('new conversation', rows);
    expect(gateway.prompts.last['conversation'], isEmpty);
  });

  test('failed requests never contaminate conversation history', () async {
    final gateway = FakeGateway()
      ..respond = () async => throw QuotaExceeded('quota');
    final chat = GeminiChat(gateway: gateway);
    await expectLater(
      chat.ask('failed question', rows),
      throwsA(isA<QuotaExceeded>()),
    );
    gateway.respond = null;
    await chat.ask('next question', rows);
    expect(gateway.prompts.last['conversation'], isEmpty);
  });

  test('rejects empty/long input without making a request', () async {
    final gateway = FakeGateway();
    final chat = GeminiChat(gateway: gateway);
    for (final q in ['', 'x' * 1501]) {
      await expectLater(chat.ask(q, rows), throwsA(isA<AiUnavailable>()));
    }
    expect(gateway.prompts, isEmpty);
  });

  test(
    'concurrent requests are rejected and reset discards pending history',
    () async {
      final pending = Completer<String>();
      final gateway = FakeGateway()..respond = () => pending.future;
      final chat = GeminiChat(gateway: gateway);
      final first = chat.ask('first', rows);
      await expectLater(
        chat.ask('duplicate', rows),
        throwsA(isA<AiUnavailable>()),
      );
      chat.reset();
      pending.complete('{"message":"Old answer","productIds":[]}');
      await first;
      gateway.respond = null;
      await chat.ask('fresh', rows);
      expect(gateway.prompts.last['conversation'], isEmpty);
    },
  );

  test(
    'timeout releases request lock and does not save late responses',
    () async {
      final pending = Completer<String>();
      final gateway = FakeGateway()..respond = () => pending.future;
      final chat = GeminiChat(
        gateway: gateway,
        timeout: const Duration(milliseconds: 15),
      );
      await expectLater(
        chat.ask('slow', rows),
        throwsA(isA<TimeoutException>()),
      );
      pending.complete('{"message":"Late answer","productIds":[]}');
      gateway.respond = null;
      await chat.ask('retry', rows);
      expect(gateway.prompts.last['conversation'], isEmpty);
    },
  );

  Catalog catalogue() => Catalog.preview(
    products: [
      Product(
        id: 'P1',
        name: 'Rice',
        unit: '1 kg',
        cat: 'rice',
        price: 100,
        disc: 80,
        stock: 4,
        barcode: '4006381333931',
      ),
    ],
  );

  test(
    'AI suggestions use canonical discounted price and never mutate cart',
    () async {
      final gateway = FakeGateway();
      final cat = catalogue();
      final cart = CartState();
      final bot = Assistant(cat, cart, ai: GeminiChat(gateway: gateway));
      final result = await bot.typed('Suggest ingredients');
      expect(result.aiGenerated, isTrue);
      expect(result.productIds, ['P1']);
      expect(result.opts.first.label, contains('৳80'));
      expect(gateway.prompts.single['catalogue'][0]['priceBdt'], 80);
      expect(cart.count, 0);
      cat.dispose();
      cart.dispose();
    },
  );

  test('product IDs/barcodes and quick actions bypass Gemini', () async {
    final gateway = FakeGateway();
    final cat = catalogue();
    final cart = CartState();
    final bot = Assistant(cat, cart, ai: GeminiChat(gateway: gateway));
    expect((await bot.typed('p1')).productId, 'P1');
    expect((await bot.typed('4006381333931')).productId, 'P1');
    expect((await bot.step('cats', null)).opts, isNotEmpty);
    expect(gateway.prompts, isEmpty);
    cat.dispose();
    cart.dispose();
  });

  test(
    'quota failure clearly labels catalogue fallback and keeps cart untouched',
    () async {
      final gateway = FakeGateway()
        ..respond = () async => throw QuotaExceeded('private SDK details');
      final cat = catalogue();
      final cart = CartState();
      final bot = Assistant(cat, cart, ai: GeminiChat(gateway: gateway));
      final result = await bot.typed('Rice');
      expect(result.aiGenerated, isFalse);
      expect(result.text, contains('quota'));
      expect(result.text, contains('Gemini noy'));
      expect(result.text, contains('৳80'));
      expect(result.text, isNot(contains('private SDK details')));
      expect(cart.count, 0);
      cat.dispose();
      cart.dispose();
    },
  );
}
