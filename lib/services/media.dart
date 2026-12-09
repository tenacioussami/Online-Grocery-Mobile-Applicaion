import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../core/utils.dart';
import 'repo.dart';

/// Small catalogue photos use separate Firestore documents, so the Spark-plan
/// app needs no paid storage bucket and product-list snapshots stay small.
class MediaService {
  static const maxBytes = 220 * 1024;
  static const maxEncodedLength = 300400;
  static final _cache = <String, Future<Uint8List?>>{};

  static Future<Uint8List> prepare(XFile file) async {
    if (await file.length() > 20 * 1024 * 1024) {
      throw AppException('Choose a photo smaller than 20 MB.');
    }
    return compute(compressPhoto, await file.readAsBytes());
  }

  static Future<Uint8List?> load(String id, int version) {
    final key = '$id:$version';
    if (_cache.length >= 80) _cache.remove(_cache.keys.first);
    return _cache.putIfAbsent(key, () async {
      try {
        final snap = await Repo.db.collection('media').doc(id).get();
        final encoded = snap.data()?['data'];
        if (encoded is! String || encoded.length > maxEncodedLength) {
          _cache.remove(key);
          return null;
        }
        return base64Decode(encoded);
      } catch (_) {
        _cache.remove(
          key,
        ); // A later rebuild retries transient/offline failures.
        return null;
      }
    });
  }

  static Map<String, dynamic> data(Uint8List bytes) {
    if (bytes.length > maxBytes) throw AppException('Photo is too large.');
    return {'data': base64Encode(bytes), 'contentType': 'image/jpeg'};
  }
}

/// Top-level so Flutter can compress away from the UI isolate on Android.
Uint8List compressPhoto(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null)
    throw AppException('Choose a supported JPEG, PNG or WebP photo.');
  image = img.bakeOrientation(image);
  if (image.width > 960 || image.height > 960) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? 960 : null,
      height: image.height > image.width ? 960 : null,
    );
  }
  for (final quality in [82, 70, 55, 40]) {
    final result = img.encodeJpg(image, quality: quality);
    if (result.length <= MediaService.maxBytes)
      return Uint8List.fromList(result);
  }
  image = img.copyResize(
    image,
    width: image.width >= image.height ? 480 : null,
    height: image.height > image.width ? 480 : null,
  );
  final result = img.encodeJpg(image, quality: 60);
  if (result.length > MediaService.maxBytes)
    throw AppException('Choose a smaller photo.');
  return Uint8List.fromList(result);
}
