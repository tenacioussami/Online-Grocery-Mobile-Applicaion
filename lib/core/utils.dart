import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:latlong2/latlong.dart';

class AppException implements Exception {
  final String message;
  AppException(this.message);
  @override
  String toString() => message;
}

String money(num n) {
  final v = n.round().abs();
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}৳$b';
}

const _mon = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
String fDate(DateTime d) => '${d.day} ${_mon[d.month - 1]} ${d.year}';
String fTime(DateTime d) {
  var h = d.hour % 12;
  if (h == 0) h = 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

String fDateTime(DateTime d) => '${fDate(d)}, ${fTime(d)}';
String ago(DateTime d) {
  final s = DateTime.now().difference(d).inSeconds;
  if (s < 60) return 'just now';
  if (s < 3600) return '${s ~/ 60} min ago';
  if (s < 86400) return '${s ~/ 3600} h ago';
  return fDate(d);
}

DateTime toDate(dynamic v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  return DateTime.now();
}

final emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
final phoneRe = RegExp(r'^01[3-9]\d{8}$');
final nameRe = RegExp(r"^[A-Za-zঀ-৿][A-Za-zঀ-৿ .'-]{1,}$");

String cleanPhone(String p) {
  var c = p.replaceAll(RegExp(r'[\s-]'), '');
  if (c.startsWith('+88')) {
    c = c.substring(3);
  } else if (c.startsWith('88') && c.length == 13) {
    c = c.substring(2);
  }
  return c;
}

String maskPhone(String p) {
  final c = cleanPhone(p);
  if (c.length < 7) return c;
  return '${c.substring(0, 3)}****${c.substring(c.length - 4)}';
}

String maskEmail(String e) {
  final i = e.indexOf('@');
  if (i < 2) return e;
  return '${e.substring(0, 2)}***${e.substring(i)}';
}

bool luhn(String s) {
  final d = s.replaceAll(RegExp(r'\D'), '');
  if (d.length < 13 || d.length > 19) return false;
  var sum = 0;
  for (var i = 0; i < d.length; i++) {
    var n = int.parse(d[d.length - 1 - i]);
    if (i.isOdd) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
  }
  return sum % 10 == 0;
}

/// Adds the EAN-13 check digit to a 12-digit number.
String ean13(String base12) {
  var t = 0;
  for (var i = 0; i < 12; i++) {
    t += int.parse(base12[i]) * (i.isOdd ? 3 : 1);
  }
  return base12 + ((10 - t % 10) % 10).toString();
}

bool isEan13(String c) =>
    RegExp(r'^\d{13}$').hasMatch(c) && ean13(c.substring(0, 12)) == c;

final _rnd = Random.secure();

/// Cryptographically random numeric code (used for every OTP).
String randomDigits(int n) => List.generate(n, (_) => _rnd.nextInt(10)).join();
String randomRef(String prefix) =>
    prefix +
    List.generate(
      8,
      (_) => 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'[_rnd.nextInt(32)],
    ).join();
String sha(String s) => sha256.convert(utf8.encode(s)).toString();

final Distance _dist = Distance();
double km(LatLng a, LatLng b) => _dist.as(LengthUnit.Meter, a, b) / 1000.0;
LatLng lerpLL(LatLng a, LatLng b, double t) => LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );

String errText(Object e) {
  if (e is AppException) return e.message;
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please log in.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak (min 6 characters).';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Wrong email/phone or password.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a minute and try again.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is OFF. Turn it on in Firebase console > Authentication > Sign-in method.';
      case 'requires-recent-login':
        return 'Please log out and log in again, then retry.';
    }
    return e.message ?? e.code;
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied')
      return 'Permission denied by Firestore rules. Did you publish firestore.rules? (README step 6)';
    if (e.code == 'unavailable')
      return 'Cannot reach Firebase. Check internet.';
    return e.message ?? e.code;
  }
  return e.toString().replaceFirst('Exception: ', '');
}
