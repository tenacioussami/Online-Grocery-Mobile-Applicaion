import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-persisted saved items, separated by the signed-in account.
class SavedProducts extends ChangeNotifier {
  SavedProducts._(this.uid) {
    _load();
  }
  final String uid;
  static final _stores = <String, SavedProducts>{};
  static SavedProducts forUser(String uid) =>
      _stores.putIfAbsent(uid, () => SavedProducts._(uid));
  final ids = <String>{};
  final _touched = <String>{};
  String get _key => 'saved_products_${uid.isEmpty ? 'preview' : uid}';
  bool contains(String id) => ids.contains(id);
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final id in prefs.getStringList(_key) ?? <String>[]) {
      if (!_touched.contains(id)) ids.add(id);
    }
    notifyListeners();
  }

  Future<void> toggle(String id) async {
    _touched.add(id);
    if (!ids.remove(id)) ids.add(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, ids.toList());
  }
}
