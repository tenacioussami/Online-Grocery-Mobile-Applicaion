import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/config.dart';
import '../core/utils.dart';
import '../core/pricing.dart';
import '../models/models.dart';
import 'seed_data.dart';
import 'media.dart';

/// All Firestore reads/writes. Both phones talk to the same collections,
/// so any change made on one phone appears on the other in real time.
class Repo {
  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get users =>
      db.collection('users');
  static CollectionReference<Map<String, dynamic>> get phones =>
      db.collection('phones');
  static CollectionReference<Map<String, dynamic>> get products =>
      db.collection('products');
  static CollectionReference<Map<String, dynamic>> get offers =>
      db.collection('offers');
  static CollectionReference<Map<String, dynamic>> get carts =>
      db.collection('carts');
  static CollectionReference<Map<String, dynamic>> get orders =>
      db.collection('orders');
  static CollectionReference<Map<String, dynamic>> get refunds =>
      db.collection('refunds');
  static CollectionReference<Map<String, dynamic>> get notes =>
      db.collection('notifications');
  static CollectionReference<Map<String, dynamic>> get otps =>
      db.collection('otps');

  // ------------------------------------------------------------ notifications
  /// to = a user id, 'admins' or 'all' (every customer).
  static Future<void> notify(
    String to,
    String title,
    String body, {
    String type = 'info',
    String ref = '',
  }) =>
      notes.add({
        'to': to,
        'title': title,
        'body': body,
        'type': type,
        'ref': ref,
        'createdAt': Timestamp.now(),
      });

  // ------------------------------------------------------------ OTP (random, stored + verified in Firestore)
  static Future<({String id, String code})> createOtp({
    required String uid,
    required String purpose,
    String orderId = '',
    int minutes = AppConfig.otpMinutes,
  }) async {
    final code = randomDigits(6);
    final ref = await otps.add({
      'uid': uid,
      'purpose': purpose,
      'orderId': orderId,
      'code': code,
      'tries': 0,
      'used': false,
      'expiresAt': Timestamp.fromDate(
        DateTime.now().add(Duration(minutes: minutes)),
      ),
      'createdAt': Timestamp.now(),
    });
    return (id: ref.id, code: code);
  }

  static Future<void> verifyOtp(String id, String code) async {
    final c = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(c))
      throw AppException('Enter the 6-digit code.');
    final ref = otps.doc(id);
    final s = await ref.get();
    if (!s.exists) throw AppException('Code not found. Please resend.');
    final m = s.data()!;
    if (m['used'] == true)
      throw AppException('This code was already used. Request a new one.');
    if (DateTime.now().isAfter(toDate(m['expiresAt'])))
      throw AppException('Code expired. Tap "Resend code".');
    final tries = asInt(m['tries']);
    if (tries >= AppConfig.otpTries)
      throw AppException('Too many wrong tries. Request a new code.');
    if (asStr(m['code']) != c) {
      await ref.update({'tries': tries + 1});
      final left = AppConfig.otpTries - tries - 1;
      throw AppException(
        left > 0
            ? 'Wrong code. $left ${left == 1 ? 'try' : 'tries'} left.'
            : 'Wrong code. No tries left - request a new code.',
      );
    }
    await ref.update({'used': true, 'usedAt': Timestamp.now()});
  }

  // ------------------------------------------------------------ orders
  static String newOrderId() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'SW${two(n.year % 100)}${two(n.month)}${two(n.day)}-${randomDigits(4)}';
  }

  /// Places an order in ONE transaction: checks live stock, reduces stock,
  /// deducts used points and saves the order. Fails safely if stock ran out.
  static Future<String> placeOrder({
    required AppUser user,
    required List<OrderItem> items,
    required String type,
    Address? address,
    required String slot,
    required String branch,
    required int sub,
    required int discount,
    required int fee,
    required int pointsUsed,
    required int total,
    required String payMethod,
    required String payStatus,
    String payRef = '',
  }) async {
    if (items.isEmpty) throw AppException('Your cart is empty.');
    final id = newOrderId();
    final ref = orders.doc(id);
    await db.runTransaction((tx) async {
      final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final it in items) {
        snaps.add(await tx.get(products.doc(it.pid)));
      }
      DocumentSnapshot<Map<String, dynamic>>? us;
      if (pointsUsed > 0) us = await tx.get(users.doc(user.uid));
      for (var i = 0; i < items.length; i++) {
        final s = snaps[i];
        if (!s.exists)
          throw AppException('${items[i].name} is no longer available.');
        final stock = asInt(s.data()!['stock']);
        if (stock < items[i].qty) {
          throw AppException(
            stock <= 0
                ? '${items[i].name} just went out of stock.'
                : 'Only $stock left of ${items[i].name}. Please update your cart.',
          );
        }
      }
      if (us != null) {
        final pts = asInt(us.data()?['points']);
        if (pts < pointsUsed) throw AppException('You only have $pts points.');
        tx.update(us.reference, {'points': FieldValue.increment(-pointsUsed)});
      }
      for (final it in items) {
        tx.update(products.doc(it.pid), {
          'stock': FieldValue.increment(-it.qty),
          'sold': FieldValue.increment(it.qty),
        });
      }
      final now = Timestamp.now();
      tx.set(ref, {
        'uid': user.uid,
        'customerName': user.name,
        'customerPhone': user.phone,
        'type': type,
        'items': items.map((e) => e.toMap()).toList(),
        'sub': sub,
        'discount': discount,
        'fee': fee,
        'pointsUsed': pointsUsed,
        'total': total,
        'address': address?.toMap(),
        'slot': slot,
        'branch': branch,
        'payMethod': payMethod,
        'payStatus': payStatus,
        'payRef': payRef,
        'status': 'placed',
        'history': [
          {'s': 'placed', 'at': now, 'note': ''},
        ],
        'refundStatus': '',
        'cancelRequested': false,
        'createdAt': now,
      });
    });
    await notify(
      'admins',
      'New order $id',
      '${user.name} - ${money(total)} - ${type == 'delivery' ? 'Home delivery' : 'Store pickup'} (${payLabel(payMethod)})',
      type: 'order',
      ref: id,
    );
    await notify(
      user.uid,
      'Order placed',
      'We received order $id. You will get an update when it is confirmed.',
      type: 'order',
      ref: id,
    );
    return id;
  }

  /// Customer asks to cancel (admin decides, so stock + points are restored safely).
  static Future<void> requestCancel(AppOrder o, String reason) async {
    await orders.doc(o.id).update({
      'cancelRequested': true,
      'cancelReason': reason,
    });
    await notify(
      'admins',
      'Cancel request ${o.id}',
      '${o.customerName}: $reason',
      type: 'order',
      ref: o.id,
    );
  }

  /// Admin moves the order forward. Creates the handover OTP, awards points, restocks on cancel.
  static Future<void> setStatus(
    AppOrder o,
    String s, {
    String note = '',
  }) async {
    final upd = <String, dynamic>{
      'status': s,
      'history': FieldValue.arrayUnion([
        {'s': s, 'at': Timestamp.now(), 'note': note},
      ]),
    };
    String title = statusLabel(s), body = 'Order ${o.id}';
    if (s == 'confirmed')
      body = 'Order ${o.id} is confirmed. We are preparing it.';
    if (s == 'packed') body = 'Order ${o.id} is packed.';
    if (s == 'out' || s == 'ready') {
      final otp = await createOtp(
        uid: o.uid,
        purpose: 'handover',
        orderId: o.id,
        minutes: 60 * 24 * 3,
      );
      upd['handoverHash'] = sha('${o.id}:${otp.code}');
      upd['handoverOtpId'] = otp.id;
      if (s == 'out') {
        title = 'Out for delivery';
        body =
            'Rider is on the way with ${o.id}. Track live and give your delivery code only when you receive the items.';
      } else {
        title = 'Ready for pickup at ${o.branch}';
        body = 'Order ${o.id} is ready. Show your pickup code at the counter.';
      }
    }
    if (s == 'delivered' || s == 'collected') {
      final pts = o.total ~/ AppConfig.takaPerPoint;
      upd['pointsEarned'] = pts;
      if (o.payStatus == 'due') upd['payStatus'] = 'paid';
      if (pts > 0)
        await users.doc(o.uid).update({'points': FieldValue.increment(pts)});
      title = s == 'delivered' ? 'Delivered' : 'Collected';
      body =
          'Thanks for shopping! Order ${o.id} is complete.${pts > 0 ? ' You earned $pts points.' : ''}';
    }
    if (s == 'cancelled') {
      final b = db.batch();
      for (final it in o.items) {
        b.update(products.doc(it.pid), {
          'stock': FieldValue.increment(it.qty),
          'sold': FieldValue.increment(-it.qty),
        });
      }
      if (o.pointsUsed > 0)
        b.update(users.doc(o.uid), {
          'points': FieldValue.increment(o.pointsUsed),
        });
      await b.commit();
      upd['cancelReason'] = note.isEmpty ? o.cancelReason : note;
      upd['cancelRequested'] = false;
      body =
          'Order ${o.id} was cancelled.${note.isEmpty ? '' : ' Reason: $note'}${o.payStatus == 'demo_paid' ? ' You can request a refund from the order page.' : ''}';
    }
    await orders.doc(o.id).update(upd);
    await notify(o.uid, title, body, type: 'order', ref: o.id);
  }

  /// Rider/admin enters the customer's code. Compared with the stored hash.
  static Future<void> confirmHandover(AppOrder o, String code) async {
    final c = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(c))
      throw AppException('Enter the 6-digit code the customer shows you.');
    if (o.handoverHash.isEmpty)
      throw AppException('No code was created for this order.');
    if (sha('${o.id}:$c') != o.handoverHash)
      throw AppException(
        'Wrong code. Ask the customer to open the order and read the code again.',
      );
    await setStatus(
      o,
      o.isDelivery ? 'delivered' : 'collected',
      note: 'Verified with customer code',
    );
  }

  // ------------------------------------------------------------ refunds
  static Future<void> requestRefund({
    required AppOrder o,
    required int amount,
    required String reason,
    required String details,
    required String destMethod,
    required String destAccount,
  }) async {
    final now = Timestamp.now();
    await refunds.add({
      'orderId': o.id,
      'uid': o.uid,
      'customerName': o.customerName,
      'amount': amount,
      'reason': reason,
      'details': details,
      'destMethod': destMethod,
      'destAccount': destAccount,
      'status': 'requested',
      'remarks': '',
      'history': [
        {'s': 'requested', 'at': now, 'note': reason},
      ],
      'createdAt': now,
    });
    await orders.doc(o.id).update({'refundStatus': 'requested'});
    await notify(
      'admins',
      'Refund request ${o.id}',
      '${o.customerName} asked for ${money(amount)} - $reason',
      type: 'refund',
      ref: o.id,
    );
  }

  static Future<void> setRefundStatus(
    Refund r,
    String s, {
    String remarks = '',
  }) async {
    await refunds.doc(r.id).update({
      'status': s,
      'remarks': remarks.isEmpty ? r.remarks : remarks,
      'history': FieldValue.arrayUnion([
        {'s': s, 'at': Timestamp.now(), 'note': remarks},
      ]),
    });
    final ou = <String, dynamic>{'refundStatus': s};
    if (s == 'completed') ou['payStatus'] = 'refunded';
    await orders.doc(r.orderId).update(ou);
    final msg = {
      'approved':
          'Your refund of ${money(r.amount)} for ${r.orderId} is approved. We will process it soon.',
      'rejected':
          'Your refund for ${r.orderId} was rejected. ${remarks.isEmpty ? '' : 'Reason: $remarks'}',
      'processing':
          'Refund for ${r.orderId} is being processed to ${r.destMethod} ${r.destAccount}.',
      'completed':
          '${money(r.amount)} refund for ${r.orderId} has been sent to ${r.destMethod} ${r.destAccount}.',
    }[s];
    await notify(
      r.uid,
      'Refund ${refundLabel(s).toLowerCase()}',
      msg ?? 'Refund status: ${refundLabel(s)}',
      type: 'refund',
      ref: r.orderId,
    );
  }

  // ------------------------------------------------------------ products
  static Future<void> saveProduct(
    Product p, {
    Uint8List? photo,
    bool removePhoto = false,
  }) async {
    final batch = db.batch();
    final data = p.toMap();
    if (photo != null) {
      batch.set(
        db.collection('media').doc('product_${p.id}'),
        MediaService.data(photo),
      );
    } else if (removePhoto) {
      batch.delete(db.collection('media').doc('product_${p.id}'));
    }
    batch.set(products.doc(p.id), data, SetOptions(merge: true));
    await batch.commit();
  }

  static Future<void> deleteProduct(String id) async {
    final batch = db.batch();
    batch.delete(products.doc(id));
    batch.delete(db.collection('media').doc('product_$id'));
    await batch.commit();
  }

  static Future<int> seedCatalog() async {
    final list = seedProducts();
    final b = db.batch();
    for (final p in list) {
      b.set(products.doc(p.id), p.toMap());
    }
    await b.commit();
    return list.length;
  }

  /// Gives every product without a valid / unique barcode a new EAN-13 barcode.
  static Future<int> fixBarcodes(List<Product> all) async {
    final used = <String>{};
    final bad = <Product>[];
    for (final p in all) {
      if (isEan13(p.barcode) && used.add(p.barcode)) continue;
      bad.add(p);
    }
    if (bad.isEmpty) return 0;
    final b = db.batch();
    for (final p in bad) {
      final code = nextBarcode(used);
      used.add(code);
      b.update(products.doc(p.id), {'barcode': code});
    }
    await b.commit();
    return bad.length;
  }

  static String nextBarcode(Set<String> used) {
    for (var n = 100; n <= 999; n++) {
      final c = ean13(AppConfig.barcodePrefix + n.toString());
      if (!used.contains(c)) return c;
    }
    return ean13('2${randomDigits(11)}'); // in-store range fallback
  }

  static String nextProductId(Iterable<String> ids) {
    var max = 1000;
    for (final id in ids) {
      final n = int.tryParse(id.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (n > max) max = n;
    }
    return 'P${max + 1}';
  }

  // ------------------------------------------------------------ offers
  static Future<void> saveOffer(
    Offer o, {
    Uint8List? banner,
    bool removeBanner = false,
  }) async {
    final error = validateOffer(o);
    if (error != null) throw AppException(error);
    final ref = offers.doc(o.id.isEmpty ? null : o.id);
    final batch = db.batch();
    final data = o.toMap();
    if (o.id.isEmpty) data['createdAt'] = Timestamp.now();
    batch.set(ref, data, SetOptions(merge: true));
    if (banner != null) {
      batch.set(
        db.collection('media').doc('offer_${ref.id}'),
        MediaService.data(banner),
      );
    } else if (removeBanner) {
      batch.delete(db.collection('media').doc('offer_${ref.id}'));
    }
    if (o.notifyCustomers && o.active) {
      batch.set(notes.doc(), {
        'to': 'all',
        'title': '${o.occasion}: ${o.title}',
        'body':
            '${o.pct}% off on ${o.scopeLabel}. ${o.isUpcoming ? 'Starts ${fDateTime(o.start)}. ' : ''}Ends ${fDateTime(o.end)}.',
        'titleBn':
            '${o.occasionBn.isEmpty ? o.occasion : o.occasionBn}: ${o.titleBn.isEmpty ? o.title : o.titleBn}',
        'bodyBn':
            '${o.pct}% ছাড়। শুরু ${fDateTime(o.start)}। শেষ ${fDateTime(o.end)}।',
        'type': 'offer',
        'ref': ref.id,
        'createdAt': Timestamp.now(),
      });
    }
    await batch.commit();
  }

  static Future<void> endOffer(Offer o) =>
      offers.doc(o.id).update({'active': false, 'end': Timestamp.now()});
}
