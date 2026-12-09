import 'package:firebase_core/firebase_core.dart';
// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'core/language.dart';
import 'core/utils.dart';
import 'firebase_options.dart';
import 'models/models.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth_screens.dart';
import 'screens/customer/account_screens.dart';
import 'screens/customer/shell.dart';
import 'services/tracking.dart';
import 'services/ai_setup.dart';
import 'state/admin_data.dart';
import 'state/cart.dart';
import 'state/catalog.dart';
import 'state/notes.dart';
import 'state/session.dart';
import 'widgets/common.dart';

final navKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLanguage.instance.load();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    runApp(SetupErrorApp(error: errText(e)));
    return;
  }
  await AiSetup.initialize();
  final cart = CartState();
  final notes = NoteCenter();
  final admin = AdminData();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: cart),
        ChangeNotifierProvider.value(value: notes),
        ChangeNotifierProvider.value(value: admin),
        ChangeNotifierProvider.value(value: RiderTracker.I),
        ChangeNotifierProvider(create: (_) => Catalog()),
        ChangeNotifierProvider(create: (_) => Session(cart, notes, admin)),
      ],
      child: const BazarSodaiApp(),
    ),
  );
}

class BazarSodaiApp extends StatefulWidget {
  const BazarSodaiApp({super.key});
  @override
  State<BazarSodaiApp> createState() => _BazarSodaiAppState();
}

class _BazarSodaiAppState extends State<BazarSodaiApp> {
  @override
  void initState() {
    super.initState();
    // Live pop-up banner whenever the OTHER phone creates a notification for us.
    context.read<NoteCenter>().onNew = (AppNote n) {
      final admin = context.read<Session>().isAdmin;
      messengerKey.currentState?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          backgroundColor: kGreenDark,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              LText(
                language(context).isBangla && n.titleBn.isNotEmpty
                    ? n.titleBn
                    : n.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              LText(
                language(context).isBangla && n.bodyBn.isNotEmpty
                    ? n.bodyBn
                    : n.body,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          action: n.ref.isEmpty
              ? null
              : SnackBarAction(
                  label: 'VIEW',
                  textColor: kYellow,
                  onPressed: () {
                    final ctx = navKey.currentContext;
                    if (ctx != null) openNote(ctx, n, admin: admin);
                  },
                ),
        ),
      );
    };
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppLanguage.instance,
    builder: (context, _) => LanguageScope(
      language: AppLanguage.instance,
      child: MaterialApp(
        title: 'Bazar-Sodai',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        locale: AppLanguage.instance.locale,
        supportedLocales: const [Locale('en'), Locale('bn')],
        // ignore: deprecated_member_use
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        navigatorKey: navKey,
        scaffoldMessengerKey: messengerKey,
        home: const AuthGate(),
      ),
    ),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool? onboarded;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => onboarded = p.getBool('onboarded') ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    switch (s.phase) {
      case Phase.loading:
        return const SplashScreen();
      case Phase.signedOut:
        if (onboarded == null) return const SplashScreen();
        if (!onboarded!)
          return OnboardingScreen(
            onDone: () => setState(() => onboarded = true),
          );
        return const LoginScreen();
      case Phase.verify:
        return const VerifyAccountScreen();
      case Phase.customer:
        return const CustomerShell();
      case Phase.admin:
        return const AdminShell();
      case Phase.error:
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Note(
                    s.error ?? 'Something went wrong',
                    icon: Icons.error_outline,
                    color: kRed,
                    bg: kRedLight,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => s.signOut(),
                    child: const LText('Log out and try again'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
