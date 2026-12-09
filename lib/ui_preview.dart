// Optional offline visual preview: flutter run -t lib/ui_preview.dart
// Uses local sample products. Does not initialize or write to Firebase.
// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/language.dart';
import 'core/theme.dart';
import 'models/models.dart';
import 'screens/admin/offer_studio.dart';
import 'screens/customer/shell.dart';
import 'services/seed_data.dart';
import 'state/admin_data.dart';
import 'state/cart.dart';
import 'state/catalog.dart';
import 'state/notes.dart';
import 'state/session.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OfflinePreview());
}

class OfflinePreview extends StatefulWidget {
  const OfflinePreview(
      {super.key, this.showControls = true, this.initialAdmin = false});
  final bool showControls, initialAdmin;
  @override
  State<OfflinePreview> createState() => _OfflinePreviewState();
}

class _OfflinePreviewState extends State<OfflinePreview> {
  final cart = CartState();
  final notes = NoteCenter();
  final admin = AdminData();
  late final Catalog catalog;
  late final Session session;
  late bool studio;
  @override
  void initState() {
    super.initState();
    studio = widget.initialAdmin;
    cart.items = {'P1003': 1, 'P1001': 1};
    final now = DateTime.now();
    catalog = Catalog.preview(
      products: seedProducts(),
      offers: [
        Offer(
          id: 'preview',
          title: 'Year End Offer',
          titleBn: 'বছর শেষের অফার',
          occasion: 'Year End',
          occasionBn: 'বছর শেষ',
          scope: 'cat',
          pct: 20,
          cats: ['veg'],
          start: now.subtract(const Duration(hours: 1)),
          end: now.add(const Duration(hours: 3)),
        ),
      ],
    );
    session = Session.preview(
      cart,
      notes,
      admin,
      previewUser: AppUser(
        uid: 'preview',
        name: 'Sami',
        email: 'preview@example.com',
        phone: '',
        role: 'customer',
        verified: true,
        points: 120,
        createdAt: now,
        addresses: [
          Address(
            label: 'Home',
            name: 'Sami',
            phone: '',
            line: 'Solmaid',
            area: 'Vatara',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    catalog.dispose();
    session.dispose();
    cart.dispose();
    notes.dispose();
    admin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: notes),
          ChangeNotifierProvider.value(value: admin),
          ChangeNotifierProvider.value(value: catalog),
          ChangeNotifierProvider.value(value: session),
        ],
        child: AnimatedBuilder(
          animation: AppLanguage.instance,
          builder: (context, _) => LanguageScope(
            language: AppLanguage.instance,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: appTheme(),
              locale: AppLanguage.instance.locale,
              supportedLocales: const [Locale('en'), Locale('bn')],
              // ignore: deprecated_member_use
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Builder(
                builder: (context) => Scaffold(
                  body: studio
                      ? OfferFormScreen(offer: catalog.offers.first)
                      : const HomeTab(),
                  bottomNavigationBar: SafeArea(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (!studio)
                        CustomerBottomNav(selectedIndex: 0, onSelected: (_) {}),
                      if (widget.showControls)
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: LText(
                                    'Offline UI preview · sample data',
                                    style:
                                        TextStyle(fontSize: 11, color: kMuted),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      setState(() => studio = !studio),
                                  child:
                                      LText(studio ? 'Home' : 'Offer studio'),
                                ),
                              ],
                            )),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
