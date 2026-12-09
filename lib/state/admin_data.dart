import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/repo.dart';

/// Live data for the admin phone: every order, refund and customer.
class AdminData extends ChangeNotifier {
  bool _on = false;
  final List<StreamSubscription> _subs = [];
  List<AppOrder> orders = [];
  List<Refund> refunds = [];
  List<AppUser> customers = [];
  bool loaded = false;

  void bind(bool on) {
    if (on == _on) return;
    _on = on;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    orders = [];
    refunds = [];
    customers = [];
    loaded = false;
    notifyListeners();
    if (!on) return;
    _subs.add(
      Repo.orders.snapshots().listen((s) {
        orders = s.docs.map((d) => AppOrder.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        loaded = true;
        notifyListeners();
      }, onError: (Object e) {}),
    );
    _subs.add(
      Repo.refunds.snapshots().listen((s) {
        refunds = s.docs.map((d) => Refund.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
      }, onError: (Object e) {}),
    );
    _subs.add(
      Repo.users.snapshots().listen((s) {
        customers = s.docs
            .map((d) => AppUser.fromMap(d.id, d.data()))
            .where((u) => u.role != 'admin')
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
      }, onError: (Object e) {}),
    );
  }

  AppOrder? order(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  List<AppOrder> ordersOf(String uid) =>
      orders.where((o) => o.uid == uid).toList();
  int get newOrders => orders.where((o) => o.status == 'placed').length;
  int get openRefunds => refunds.where((r) => r.status == 'requested').length;
}
