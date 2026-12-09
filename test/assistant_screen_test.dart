import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shwapno_app/core/language.dart';
import 'package:shwapno_app/models/models.dart';
import 'package:shwapno_app/screens/customer/assistant_screen.dart';
import 'package:shwapno_app/services/gemini_chat.dart';
import 'package:shwapno_app/state/admin_data.dart';
import 'package:shwapno_app/state/cart.dart';
import 'package:shwapno_app/state/catalog.dart';
import 'package:shwapno_app/state/notes.dart';
import 'package:shwapno_app/state/session.dart';

class PendingGateway implements AiGateway {
  final response = Completer<String>();
  @override
  Future<String> generate(String prompt) => response.future;
}

Widget fixture(AiGateway gateway, {bool bangla = false}) {
  final cart = CartState();
  final notes = NoteCenter();
  final admin = AdminData();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => cart),
      ChangeNotifierProvider(
        create: (_) => Catalog.preview(
          products: [
            Product(
              id: 'P1',
              name: 'Rice',
              unit: '1 kg',
              cat: 'rice',
              price: 100,
              stock: 3,
              barcode: '4006381333931',
            ),
          ],
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => Session.preview(
          cart,
          notes,
          admin,
          previewUser: AppUser(
            uid: 'test',
            name: 'Test',
            email: '',
            phone: '',
            role: 'customer',
            verified: true,
            points: 0,
            addresses: [],
            createdAt: DateTime(2026),
          ),
        ),
      ),
    ],
    child: LanguageScope(
      language: AppLanguage()..isBangla = bangla,
      child: MaterialApp(
        home: AssistantScreen(ai: GeminiChat(gateway: gateway)),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'small-phone chat locks input, renders a reply and resets history',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = PendingGateway();
      await tester.pumpWidget(fixture(gateway));
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'Suggest dinner');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      gateway.response.complete(
        '{"message":"Try rice for dinner.","productIds":["P1"]}',
      );
      await tester.pumpAndSettle();
      expect(find.text('Gemini AI'), findsOneWidget);
      expect(find.text('Try rice for dinner.'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Start over'));
      await tester.pumpAndSettle();
      expect(find.text('Try rice for dinner.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('closing Bangla chat while Gemini responds is safe', (
    tester,
  ) async {
    final gateway = PendingGateway();
    await tester.pumpWidget(fixture(gateway, bangla: true));
    await tester.enterText(find.byType(TextField), 'রান্নার উপকরণ বলো');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    gateway.response.complete(
      '{"message":"চাল ব্যবহার করুন।","productIds":[]}',
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
