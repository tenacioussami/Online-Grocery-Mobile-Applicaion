import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Public configuration only. Never put a Gemini API key or debug token here.
class AiSetup {
  static const model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );
  static const webSiteKey = String.fromEnvironment('APP_CHECK_WEB_SITE_KEY');
  static bool ready = false;
  static String? problem;

  static Future<void> initialize() async {
    ready = false;
    try {
      if (kIsWeb) {
        final localDebug =
            kDebugMode &&
            const ['localhost', '127.0.0.1', '::1'].contains(Uri.base.host);
        if (!localDebug && webSiteKey.isEmpty) {
          problem =
              'Gemini setup baki: APP_CHECK_WEB_SITE_KEY diye build korun. '
              'GEMINI_SETUP_BN.md dekhun.';
          return;
        }
        await FirebaseAppCheck.instance
            .activate(
              providerWeb: localDebug
                  ? WebDebugProvider()
                  : ReCaptchaV3Provider(webSiteKey),
            )
            .timeout(const Duration(seconds: 10));
      } else if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        await FirebaseAppCheck.instance
            .activate(
              providerAndroid: kDebugMode
                  ? const AndroidDebugProvider()
                  : const AndroidPlayIntegrityProvider(),
              providerApple: kDebugMode
                  ? const AppleDebugProvider()
                  : const AppleAppAttestWithDeviceCheckFallbackProvider(),
            )
            .timeout(const Duration(seconds: 10));
      } else {
        problem = 'Gemini chat Chrome ba Android e chalun.';
        return;
      }
      ready = true;
      problem = null;
    } catch (_) {
      // App Check configuration must not stop login/catalogue/cart from opening.
      problem =
          'App Check start hoyni. Firebase App Check setup check kore '
          'app restart korun (GEMINI_SETUP_BN.md).';
    }
  }
}
