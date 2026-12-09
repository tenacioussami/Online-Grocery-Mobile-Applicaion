import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/repo.dart';
import '../services/tracking.dart';
import 'admin_data.dart';
import 'cart.dart';
import 'notes.dart';

enum Phase { loading, signedOut, verify, customer, admin, error }

class Session extends ChangeNotifier {
  /// Used only by the separate offline UI preview entry point.
  Session.preview(
    this.cart,
    this.notes,
    this.admin, {
    required AppUser previewUser,
  }) {
    user = previewUser;
    phase = Phase.customer;
  }
  Session(this.cart, this.notes, this.admin) {
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onAuth);
  }

  final CartState cart;
  final NoteCenter notes;
  final AdminData admin;
  StreamSubscription<User?>? _authSub;
  StreamSubscription? _userSub;
  Phase phase = Phase.loading;
  User? fbUser;
  AppUser? user;
  String? error;

  bool get isAdmin => AppConfig.isAdminEmail(fbUser?.email);
  String get uid => fbUser?.uid ?? '';

  void _onAuth(User? u) {
    _userSub?.cancel();
    _userSub = null;
    fbUser = u;
    user = null;
    if (u == null) {
      phase = Phase.signedOut;
      cart.bind(null);
      notes.bind(null, admin: false);
      admin.bind(false);
      notifyListeners();
      return;
    }
    phase = Phase.loading;
    notifyListeners();
    _userSub = Repo.users.doc(u.uid).snapshots().listen(
      (s) {
        if (!s.exists) {
          // Account made in Firebase console (or registration still saving): create the profile.
          Future.delayed(const Duration(seconds: 3), () async {
            if (fbUser?.uid != u.uid) return;
            final again = await Repo.users.doc(u.uid).get();
            if (again.exists) return;
            final email = (u.email ?? '').toLowerCase();
            await Repo.users.doc(u.uid).set({
              'name': u.displayName ?? email.split('@').first,
              'email': email,
              'phone': '',
              'role': AppConfig.isAdminEmail(email) ? 'admin' : 'customer',
              'verified': true,
              'points': 0,
              'addresses': [],
              'createdAt': Timestamp.now(),
            });
          });
          return;
        }
        user = AppUser.fromMap(u.uid, s.data()!);
        phase = isAdmin
            ? Phase.admin
            : (user!.verified ? Phase.customer : Phase.verify);
        cart.bind(phase == Phase.customer ? u.uid : null);
        notes.bind(u.uid, admin: isAdmin);
        admin.bind(isAdmin);
        notifyListeners();
      },
      onError: (Object e) {
        error = errText(e);
        phase = Phase.error;
        notifyListeners();
      },
    );
  }

  Future<void> signOut() async {
    await RiderTracker.I.stop();
    await FirebaseAuth.instance.signOut();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    super.dispose();
  }
}
