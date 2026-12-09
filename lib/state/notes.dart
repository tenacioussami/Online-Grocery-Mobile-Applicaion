import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/repo.dart';

/// Live in-app notifications (order updates, promotions, Dhamaka, refunds).
/// New ones pop up as a banner on the other phone instantly.
class NoteCenter extends ChangeNotifier {
  final List<StreamSubscription> _subs = [];
  final Map<String, List<AppNote>> _parts = {};
  final Set<String> _initialised = {};
  String _key = '';
  String? _uid;
  List<AppNote> notes = [];
  DateTime lastSeen = DateTime(2000);
  void Function(AppNote note)? onNew;

  void bind(String? uid, {required bool admin}) {
    final key = '$uid|$admin';
    if (key == _key) return;
    _key = key;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _parts.clear();
    _initialised.clear();
    notes = [];
    _uid = uid;
    notifyListeners();
    if (uid == null) return;
    SharedPreferences.getInstance().then((p) {
      final v = p.getInt('seen_$uid');
      if (v != null) {
        lastSeen = DateTime.fromMillisecondsSinceEpoch(v);
        notifyListeners();
      }
    });
    final targets = admin ? ['admins'] : [uid, 'all'];
    for (final t in targets) {
      _subs.add(
        Repo.notes.where('to', isEqualTo: t).snapshots().listen((s) {
          _parts[t] =
              s.docs.map((d) => AppNote.fromMap(d.id, d.data())).toList();
          final first = _initialised.add(t);
          if (!first) {
            for (final ch in s.docChanges) {
              if (ch.type == DocumentChangeType.added &&
                  !ch.doc.metadata.hasPendingWrites) {
                final data = ch.doc.data();
                if (data != null) onNew?.call(AppNote.fromMap(ch.doc.id, data));
              }
            }
          }
          notes = _parts.values.expand((e) => e).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        }, onError: (Object e) {}),
      );
    }
  }

  int get unread => notes.where((n) => n.createdAt.isAfter(lastSeen)).length;

  Future<void> markSeen() async {
    lastSeen = DateTime.now();
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setInt('seen_$uid', lastSeen.millisecondsSinceEpoch);
  }
}
