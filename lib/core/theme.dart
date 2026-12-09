// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const kGreen = Color(0xFF007A3D);
const kGreenDark = Color(0xFF006B35);
const kGreenLight = Color(0xFFE8F5E9);
const kYellow = Color(0xFFFFD200);
const kBg = Color(0xFFF8FAF7);
const kText = Color(0xFF1E231E);
const kMuted = Color(0xFF5C635C);
const kBorder = Color(0xFFE2E8E2);
const kRed = Color(0xFFC62828);
const kRedLight = Color(0xFFFDECEC);
const kAmber = Color(0xFF8A4B00);
const kAmberLight = Color(0xFFFFF3DF);
const kBlue = Color(0xFF1E40AF);
const kBlueLight = Color(0xFFE6ECFB);

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kGreen,
    primary: kGreen,
    surface: Colors.white,
  );
  final radius = BorderRadius.circular(12);
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'NotoSansBengali',
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: kText,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: kText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: kBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: kGreen, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        side: const BorderSide(color: kBorder),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontFamily: 'NotoSansBengali',
          fontSize: 10,
          color: states.contains(WidgetState.selected) ? kGreen : kMuted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500)),
      height: 64,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: kGreen,
      foregroundColor: Colors.white,
    ),
  );
}
