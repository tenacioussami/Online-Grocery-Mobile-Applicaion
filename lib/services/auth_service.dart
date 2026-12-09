import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config.dart';
import '../core/utils.dart';
import 'repo.dart';

class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Lets people log in with email OR their mobile number.
  static Future<String> resolveEmail(String idf) async {
    final t = idf.trim();
    if (t.contains('@')) {
      if (!emailRe.hasMatch(t))
        throw AppException('Enter a valid email address.');
      return t.toLowerCase();
    }
    final ph = cleanPhone(t);
    if (!phoneRe.hasMatch(ph))
      throw AppException(
        'Enter a valid email or 11-digit mobile number (01XXXXXXXXX).',
      );
    final d = await Repo.phones.doc(ph).get();
    if (!d.exists)
      throw AppException('No account found with this mobile number.');
    return asStrSafe(d.data()?['email']);
  }

  static String asStrSafe(dynamic v) => v == null ? '' : '$v';

  static Future<void> login(String idf, String password) async {
    if (password.isEmpty) throw AppException('Enter your password.');
    final email = await resolveEmail(idf);
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Creates the account. Phone uniqueness is checked in OUR database (phones collection);
  /// email uniqueness is checked by Firebase Auth.
  static Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final ph = cleanPhone(phone);
    final em = email.trim().toLowerCase();
    final taken = await Repo.phones.doc(ph).get();
    if (taken.exists)
      throw AppException(
        'This mobile number is already registered. Please log in.',
      );
    final cred = await _auth.createUserWithEmailAndPassword(
      email: em,
      password: password,
    );
    final user = cred.user!;
    final admin = AppConfig.isAdminEmail(em);
    try {
      await user.updateDisplayName(name.trim());
    } catch (_) {}
    final b = Repo.db.batch();
    b.set(Repo.users.doc(user.uid), {
      'name': name.trim(),
      'email': em,
      'phone': ph,
      'role': admin ? 'admin' : 'customer',
      'verified': admin,
      'points': 0,
      'addresses': [],
      'createdAt': Timestamp.now(),
    });
    b.set(Repo.phones.doc(ph), {'uid': user.uid, 'email': em});
    await b.commit();
    if (!admin) {
      await Repo.notify(
        'admins',
        'New customer registered',
        '${name.trim()} (${maskPhone(ph)}) created an account.',
        type: 'user',
        ref: user.uid,
      );
    }
  }

  static Future<String> sendReset(String idf) async {
    final email = await resolveEmail(idf);
    await _auth.sendPasswordResetEmail(email: email);
    return email;
  }

  static Future<void> changePassword(String current, String next) async {
    final u = _auth.currentUser;
    if (u == null || u.email == null)
      throw AppException('Please log in again.');
    await u.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: u.email!, password: current),
    );
    await u.updatePassword(next);
  }

  static Future<void> signOut() => _auth.signOut();
}

String? validatePassword(String? v) {
  final s = v ?? '';
  if (s.length < 6) return 'At least 6 characters';
  if (!RegExp(r'[A-Za-z]').hasMatch(s) || !RegExp(r'\d').hasMatch(s))
    return 'Use letters and at least one number';
  return null;
}

String? validatePhone(String? v) => phoneRe.hasMatch(cleanPhone(v ?? ''))
    ? null
    : 'Enter 11-digit BD mobile (01XXXXXXXXX)';
String? validateEmail(String? v) =>
    emailRe.hasMatch((v ?? '').trim()) ? null : 'Enter a valid email';
String? validateName(String? v) => nameRe.hasMatch((v ?? '').trim())
    ? null
    : 'Letters only, at least 2 characters';
String? requiredField(String? v) =>
    (v ?? '').trim().isEmpty ? 'Required' : null;
