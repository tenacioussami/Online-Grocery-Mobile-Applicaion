import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils.dart';
import '../core/pricing.dart';
import '../models/models.dart';
import '../services/repo.dart';

/// Live product list + Dhamaka offers (pricing lives here so every screen agrees).
class Catalog extends ChangeNotifier {
  /// Isolated UI preview / tests. Never connects to the live database.
  Catalog.preview({
    required this.products,
    this.offers = const [],
  }) {
    _byId = {for (final p in products) p.id: p};
    loaded = true;
  }
  Catalog() {
    _p = Repo.products.snapshots().listen(
      (s) {
        products = s.docs.map((d) => Product.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        _byId = {for (final p in products) p.id: p};
        loaded = true;
        error = null;
        notifyListeners();
      },
      onError: (Object e) {
        error = errText(e);
        loaded = true;
        notifyListeners();
      },
    );
    _o = Repo.offers.snapshots().listen((s) {
      offers = s.docs.map((d) => Offer.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => b.start.compareTo(a.start));
      notifyListeners();
    }, onError: (Object e) {});
    // re-evaluate offer start/end times
    _tick = Timer.periodic(
      const Duration(seconds: 1),
      (_) => notifyListeners(),
    );
  }

  StreamSubscription? _p, _o;
  Timer? _tick;
  List<Product> products = [];
  List<Offer> offers = [];
  Map<String, Product> _byId = {};
  bool loaded = false;
  String? error;

  Product? byId(String id) => _byId[id];

  /// Finds a product by barcode OR Product ID (e.g. "8941000001014" or "P1001").
  Product? byCode(String code) {
    final c = code.trim();
    if (c.isEmpty) return null;
    final up = c.toUpperCase();
    for (final p in products) {
      if (p.barcode == c || p.id.toUpperCase() == up) return p;
    }
    if (RegExp(r'^\d{12}$').hasMatch(c))
      return byCode('0$c'); // UPC-A read of an EAN-13
    return null;
  }

  List<Offer> get liveOffers => offers.where((o) => o.isLive).toList()
    ..sort((a, b) => b.pct.compareTo(a.pct));

  Offer? offerFor(Product p) {
    return bestOffer(p, offers);
  }

  int finalPrice(Product p) {
    return effectivePrice(p, offers);
  }

  int offPct(Product p) {
    final f = finalPrice(p);
    if (p.price <= 0 || f >= p.price) return 0;
    return ((p.price - f) * 100 / p.price).round();
  }

  List<Product> search(String q, {String? cat}) {
    final words = q
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    return products.where((p) {
      if (cat != null && cat != 'all' && p.cat != cat) return false;
      if (words.isEmpty) return true;
      final t = p.searchText;
      return words.every((w) => t.contains(w));
    }).toList()
      ..sort((a, b) => (b.pop + b.sold).compareTo(a.pop + a.sold));
  }

  List<Product> get deals =>
      products.where((p) => offPct(p) > 0 && p.stock > 0).toList()
        ..sort((a, b) => offPct(b).compareTo(offPct(a)));
  List<Product> get popular => products.where((p) => p.stock > 0).toList()
    ..sort((a, b) => (b.pop + b.sold * 2).compareTo(a.pop + a.sold * 2));
  List<Product> get lowStock => products.where((p) => p.stock <= 5).toList()
    ..sort((a, b) => a.stock.compareTo(b.stock));

  @override
  void dispose() {
    _p?.cancel();
    _o?.cancel();
    _tick?.cancel();
    super.dispose();
  }
}
