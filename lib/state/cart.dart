import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../models/models.dart';
import '../services/repo.dart';
import 'catalog.dart';

/// Cart is saved in Firestore (carts/{uid}) so it survives app restarts.
class CartState extends ChangeNotifier {
  String? _uid;
  StreamSubscription? _sub;
  Map<String, int> items = {};

  void bind(String? uid) {
    if (uid == _uid) return;
    _sub?.cancel();
    _sub = null;
    _uid = uid;
    items = {};
    notifyListeners();
    if (uid == null) return;
    _sub = Repo.carts.doc(uid).snapshots().listen((s) {
      final m = s.data()?['items'];
      items = m is Map
          ? {for (final e in m.entries) '${e.key}': asInt(e.value)}
          : <String, int>{};
      items.removeWhere((k, v) => v <= 0);
      notifyListeners();
    }, onError: (Object e) {});
  }

  int qty(String pid) => items[pid] ?? 0;
  int get count => items.values.fold(0, (a, b) => a + b);

  Future<void> setQty(String pid, int q) async {
    final next = Map<String, int>.from(items);
    if (q <= 0) {
      next.remove(pid);
    } else {
      next[pid] = q;
    }
    items = next;
    notifyListeners();
    await _save();
  }

  /// Returns an error message if stock is not enough, otherwise null.
  Future<String?> add(Product p, {int by = 1}) async {
    if (p.stock <= 0) return '${p.fullName} is out of stock.';
    final want = qty(p.id) + by;
    if (want > p.stock) return 'Only ${p.stock} in stock.';
    await setQty(p.id, want);
    return null;
  }

  Future<void> clear() async {
    items = {};
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final uid = _uid;
    if (uid == null) return;
    await Repo.carts.doc(uid).set({
      'items': items,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Turns the cart into order lines using live prices (offers included).
  List<OrderItem> lines(Catalog cat) {
    final out = <OrderItem>[];
    items.forEach((pid, q) {
      final p = cat.byId(pid);
      if (p == null) return;
      out.add(
        OrderItem(
          pid: p.id,
          name: p.fullName,
          unit: p.unit,
          cat: p.cat,
          price: p.price,
          finalPrice: cat.finalPrice(p),
          qty: q,
        ),
      );
    });
    return out;
  }
}

class Bill {
  final int sub, discount, fee, points, total, net;
  Bill(this.sub, this.discount, this.fee, this.points, this.total, this.net);
}

int maxRedeem(int net, int have) =>
    max(0, min(have, net * AppConfig.maxRedeemPct ~/ 100));

Bill makeBill(List<OrderItem> items, {required bool delivery, int points = 0}) {
  final sub = items.fold<int>(0, (a, i) => a + i.price * i.qty);
  final net = items.fold<int>(0, (a, i) => a + i.finalPrice * i.qty);
  final fee = delivery && net > 0 && net < AppConfig.freeDeliveryAt
      ? AppConfig.deliveryFee
      : 0;
  final pts = min(points, net * AppConfig.maxRedeemPct ~/ 100);
  return Bill(sub, sub - net, fee, pts, net + fee - pts, net);
}
