import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/utils.dart';
import '../models/models.dart';
import 'repo.dart';

Future<LatLng> currentLocation() async {
  if (!await Geolocator.isLocationServiceEnabled())
    throw AppException('Turn ON Location (GPS) on this phone and try again.');
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
    throw AppException(
      'Location permission denied. Allow it in phone Settings > Apps > Bazar-Sodai > Permissions.',
    );
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: LocationSettings(accuracy: LocationAccuracy.high),
  );
  return LatLng(pos.latitude, pos.longitude);
}

/// Runs on the ADMIN / RIDER phone. Writes the rider position into the order
/// document every few seconds; the customer's phone listens and moves the map.
class RiderTracker extends ChangeNotifier {
  RiderTracker._();
  static final RiderTracker I = RiderTracker._();

  String? orderId;
  String mode = ''; // gps | sim
  LatLng? lastPos;
  DateTime? lastAt;
  String? error;
  StreamSubscription<Position>? _gps;
  Timer? _sim;
  DateTime _lastWrite = DateTime(2000);

  bool isTracking(String id) => orderId == id;

  Future<void> startGps(AppOrder o) async {
    await stop();
    final first = await currentLocation(); // also asks permission
    orderId = o.id;
    mode = 'gps';
    error = null;
    notifyListeners();
    await _write(o.id, first, force: true);
    _gps = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen(
      (p) => _write(o.id, LatLng(p.latitude, p.longitude)),
      onError: (Object e) {
        error = errText(e);
        notifyListeners();
      },
    );
  }

  /// For indoor classroom demos: drives from the branch to the customer in ~90 seconds.
  Future<void> startSimulation(AppOrder o) async {
    await stop();
    final a = o.branchPos;
    final b = o.address?.pos ?? a;
    final mid = LatLng(a.latitude, b.longitude);
    final d1 = km(a, mid), d2 = km(mid, b), total = d1 + d2;
    const steps = 30;
    var i = 0;
    orderId = o.id;
    mode = 'sim';
    error = null;
    notifyListeners();
    await _write(o.id, a, force: true);
    _sim = Timer.periodic(const Duration(seconds: 3), (t) {
      i++;
      final dist = total * i / steps;
      LatLng pos;
      if (total <= 0) {
        pos = b;
      } else if (dist <= d1) {
        pos = lerpLL(a, mid, d1 == 0 ? 1 : dist / d1);
      } else {
        pos = lerpLL(mid, b, d2 == 0 ? 1 : (dist - d1) / d2);
      }
      _write(o.id, pos, force: true);
      if (i >= steps) {
        t.cancel();
        _sim = null;
        notifyListeners();
      }
    });
  }

  Future<void> _write(String id, LatLng p, {bool force = false}) async {
    final now = DateTime.now();
    if (!force && now.difference(_lastWrite).inMilliseconds < 2500) return;
    _lastWrite = now;
    lastPos = p;
    lastAt = now;
    notifyListeners();
    try {
      await Repo.orders.doc(id).update({
        'rider': {
          'lat': p.latitude,
          'lng': p.longitude,
          'at': Timestamp.now(),
          'mode': mode,
        },
      });
    } catch (e) {
      error = errText(e);
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _gps?.cancel();
    _gps = null;
    _sim?.cancel();
    _sim = null;
    orderId = null;
    mode = '';
    notifyListeners();
  }
}
