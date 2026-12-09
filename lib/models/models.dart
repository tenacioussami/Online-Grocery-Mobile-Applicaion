import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import '../core/config.dart';
import '../core/utils.dart';

int asInt(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
String asStr(dynamic v) => v == null ? '' : '$v';
List<String> asStrList(dynamic v) =>
    v is List ? v.map((e) => '$e').toList() : <String>[];
Map<String, dynamic> asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
double? asDouble(dynamic v) => v is num ? v.toDouble() : null;

// ---------------------------------------------------------------- products
class Product {
  final String id, brand, name, unit, cat, desc, barcode;
  final String nameBn, descBn, imageUrl;
  final int imageVersion;
  final int price, stock, pop, sold;
  final int? disc;
  final List<String> kw;

  Product({
    required this.id,
    this.brand = '',
    this.nameBn = '',
    this.descBn = '',
    this.imageUrl = '',
    this.imageVersion = 0,
    required this.name,
    this.unit = '',
    required this.cat,
    this.desc = '',
    required this.barcode,
    required this.price,
    this.disc,
    this.stock = 0,
    this.pop = 50,
    this.sold = 0,
    this.kw = const [],
  });

  String get fullName => brand.isEmpty ? name : '$brand $name';
  String get searchText =>
      '$id $barcode $brand $name $nameBn $unit ${kw.join(' ')} ${catOf(cat).name}'
          .toLowerCase();

  factory Product.fromMap(String id, Map<String, dynamic> m) {
    final d = asInt(m['disc']);
    return Product(
      id: id,
      brand: asStr(m['brand']),
      nameBn: asStr(m['nameBn']),
      descBn: asStr(m['descBn']),
      imageUrl: asStr(m['imageUrl']),
      imageVersion: asInt(m['imageVersion']),
      name: asStr(m['name']),
      unit: asStr(m['unit']),
      cat: asStr(m['cat']).isEmpty ? 'home' : asStr(m['cat']),
      desc: asStr(m['desc']),
      barcode: asStr(m['barcode']),
      price: asInt(m['price']),
      disc: d > 0 ? d : null,
      stock: asInt(m['stock']),
      pop: asInt(m['pop']),
      sold: asInt(m['sold']),
      kw: asStrList(m['kw']),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'brand': brand,
        'nameBn': nameBn,
        'descBn': descBn,
        'imageUrl': imageUrl,
        'imageVersion': imageVersion,
        'name': name,
        'unit': unit,
        'cat': cat,
        'desc': desc,
        'barcode': barcode,
        'price': price,
        'disc': disc,
        'stock': stock,
        'pop': pop,
        'sold': sold,
        'kw': kw,
        'updatedAt': Timestamp.now(),
      };
}

// ---------------------------------------------------------------- offers (Dhamaka)
class Offer {
  final String id, title, scope; // scope: all | cat | pick
  final String titleBn, occasion, occasionBn, bannerUrl;
  final int bannerVersion;
  final bool showOnHome, notifyCustomers;
  final int pct;
  final List<String> cats, pids;
  final DateTime start, end;
  final bool active;

  Offer({
    required this.id,
    required this.title,
    this.titleBn = '',
    this.occasion = 'Special Offer',
    this.occasionBn = '',
    this.bannerUrl = '',
    this.bannerVersion = 0,
    this.showOnHome = true,
    this.notifyCustomers = true,
    required this.scope,
    required this.pct,
    this.cats = const [],
    this.pids = const [],
    required this.start,
    required this.end,
    this.active = true,
  });

  bool isLiveAt(DateTime n) => active && !n.isBefore(start) && n.isBefore(end);
  bool get isLive => isLiveAt(DateTime.now());

  bool get isUpcoming => active && DateTime.now().isBefore(start);
  String get stateLabel =>
      isLive ? 'Live' : (isUpcoming ? 'Scheduled' : 'Ended');
  bool covers(Product p) =>
      scope == 'all' ||
      (scope == 'cat' && cats.contains(p.cat)) ||
      (scope == 'pick' && pids.contains(p.id));
  String get scopeLabel => scope == 'all'
      ? 'All products'
      : scope == 'cat'
          ? cats.map((c) => catOf(c).short).join(', ')
          : '${pids.length} selected products';

  factory Offer.fromMap(String id, Map<String, dynamic> m) => Offer(
        id: id,
        title: asStr(m['title']),
        titleBn: asStr(m['titleBn']),
        occasion: asStr(m['occasion']).isEmpty
            ? 'Special Offer'
            : asStr(m['occasion']),
        occasionBn: asStr(m['occasionBn']),
        bannerUrl: asStr(m['bannerUrl']),
        bannerVersion: asInt(m['bannerVersion']),
        showOnHome: m['showOnHome'] != false,
        notifyCustomers: m['notifyCustomers'] != false,
        scope: asStr(m['scope']).isEmpty ? 'all' : asStr(m['scope']),
        pct: asInt(m['pct']),
        cats: asStrList(m['cats']),
        pids: asStrList(m['pids']),
        start: toDate(m['start']),
        end: toDate(m['end']),
        active: m['active'] != false,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'titleBn': titleBn,
        'occasion': occasion,
        'occasionBn': occasionBn,
        'bannerUrl': bannerUrl,
        'bannerVersion': bannerVersion,
        'showOnHome': showOnHome,
        'notifyCustomers': notifyCustomers,
        'scope': scope,
        'pct': pct,
        'cats': cats,
        'pids': pids,
        'start': Timestamp.fromDate(start),
        'end': Timestamp.fromDate(end),
        'active': active,
        'updatedAt': Timestamp.now(),
      };
}

// ---------------------------------------------------------------- users
class Address {
  final String label, name, phone, line, area;
  final double? lat, lng;
  Address({
    required this.label,
    required this.name,
    required this.phone,
    required this.line,
    required this.area,
    this.lat,
    this.lng,
  });

  LatLng get pos => (lat != null && lng != null)
      ? LatLng(lat!, lng!)
      : (areas[area] ?? areas['Dhanmondi']!);
  String get oneLine => '$line, $area, Dhaka';

  factory Address.fromMap(Map<String, dynamic> m) => Address(
        label: asStr(m['label']),
        name: asStr(m['name']),
        phone: asStr(m['phone']),
        line: asStr(m['line']),
        area: asStr(m['area']),
        lat: asDouble(m['lat']),
        lng: asDouble(m['lng']),
      );

  Map<String, dynamic> toMap() => {
        'label': label,
        'name': name,
        'phone': phone,
        'line': line,
        'area': area,
        'lat': lat,
        'lng': lng,
      };
}

class AppUser {
  final String uid, name, email, phone, role;
  final bool verified;
  final int points;
  final List<Address> addresses;
  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.verified,
    required this.points,
    required this.addresses,
    required this.createdAt,
  });

  String get firstName =>
      name.trim().isEmpty ? 'there' : name.trim().split(' ').first;
  String get initials {
    final p =
        name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
        uid: uid,
        name: asStr(m['name']),
        email: asStr(m['email']),
        phone: asStr(m['phone']),
        role: asStr(m['role']).isEmpty ? 'customer' : asStr(m['role']),
        verified: m['verified'] == true,
        points: asInt(m['points']),
        addresses: (m['addresses'] is List)
            ? (m['addresses'] as List)
                .map((e) => Address.fromMap(asMap(e)))
                .toList()
            : <Address>[],
        createdAt: toDate(m['createdAt']),
      );
}

// ---------------------------------------------------------------- orders
const deliveryFlow = ['placed', 'confirmed', 'packed', 'out', 'delivered'];
const pickupFlow = ['placed', 'confirmed', 'packed', 'ready', 'collected'];

String statusLabel(String s) =>
    const {
      'placed': 'Order placed',
      'confirmed': 'Confirmed',
      'packed': 'Packed',
      'out': 'Out for delivery',
      'delivered': 'Delivered',
      'ready': 'Ready for pickup',
      'collected': 'Collected',
      'cancelled': 'Cancelled',
    }[s] ??
    s;

String payLabel(String m) =>
    const {
      'cod': 'Cash on Delivery',
      'counter': 'Pay at counter',
      'bkash': 'bKash',
      'nagad': 'Nagad',
      'card': 'Card',
    }[m] ??
    m;

String payStatusLabel(String s) =>
    const {
      'due': 'Due (pay on receive)',
      'demo_paid': 'Paid (demo gateway)',
      'paid': 'Paid (cash)',
      'refunded': 'Refunded',
    }[s] ??
    s;

class StatusStep {
  final String s;
  final DateTime at;
  final String note;
  StatusStep(this.s, this.at, this.note);
  factory StatusStep.fromMap(Map<String, dynamic> m) =>
      StatusStep(asStr(m['s']), toDate(m['at']), asStr(m['note']));
}

class OrderItem {
  final String pid, name, unit, cat;
  final int price, finalPrice, qty;
  OrderItem({
    required this.pid,
    required this.name,
    required this.unit,
    required this.cat,
    required this.price,
    required this.finalPrice,
    required this.qty,
  });
  int get lineTotal => finalPrice * qty;
  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        pid: asStr(m['pid']),
        name: asStr(m['name']),
        unit: asStr(m['unit']),
        cat: asStr(m['cat']),
        price: asInt(m['price']),
        finalPrice: asInt(m['finalPrice']),
        qty: asInt(m['qty']),
      );
  Map<String, dynamic> toMap() => {
        'pid': pid,
        'name': name,
        'unit': unit,
        'cat': cat,
        'price': price,
        'finalPrice': finalPrice,
        'qty': qty,
      };
}

class AppOrder {
  final String id, uid, customerName, customerPhone, type, slot, branch;
  final String payMethod,
      payStatus,
      payRef,
      status,
      refundStatus,
      cancelReason,
      handoverHash,
      handoverOtpId;
  final bool cancelRequested;
  final List<OrderItem> items;
  final int sub, discount, pointsUsed, fee, total, pointsEarned;
  final Address? address;
  final Map<String, dynamic>? rider;
  final List<StatusStep> history;
  final DateTime createdAt;

  AppOrder({
    required this.id,
    required this.uid,
    required this.customerName,
    required this.customerPhone,
    required this.type,
    required this.slot,
    required this.branch,
    required this.payMethod,
    required this.payStatus,
    required this.payRef,
    required this.status,
    required this.refundStatus,
    required this.cancelReason,
    required this.handoverHash,
    required this.handoverOtpId,
    required this.cancelRequested,
    required this.items,
    required this.sub,
    required this.discount,
    required this.pointsUsed,
    required this.fee,
    required this.total,
    required this.pointsEarned,
    required this.address,
    required this.rider,
    required this.history,
    required this.createdAt,
  });

  bool get isDelivery => type == 'delivery';
  bool get isFinished =>
      status == 'delivered' || status == 'collected' || status == 'cancelled';
  bool get isCompleted => status == 'delivered' || status == 'collected';
  List<String> get flow => isDelivery ? deliveryFlow : pickupFlow;
  int get itemCount => items.fold(0, (a, b) => a + b.qty);
  LatLng get branchPos => branchOf(branch).pos;
  LatLng? get riderPos {
    final r = rider;
    if (r == null || r['lat'] == null || r['lng'] == null) return null;
    return LatLng((r['lat'] as num).toDouble(), (r['lng'] as num).toDouble());
  }

  DateTime? get riderAt =>
      rider == null || rider!['at'] == null ? null : toDate(rider!['at']);
  String get riderMode => asStr(rider?['mode']);
  DateTime? timeOf(String s) {
    for (final h in history.reversed) {
      if (h.s == s) return h.at;
    }
    return null;
  }

  factory AppOrder.fromMap(String id, Map<String, dynamic> m) => AppOrder(
        id: id,
        uid: asStr(m['uid']),
        customerName: asStr(m['customerName']),
        customerPhone: asStr(m['customerPhone']),
        type: asStr(m['type']),
        slot: asStr(m['slot']),
        branch: asStr(m['branch']),
        payMethod: asStr(m['payMethod']),
        payStatus: asStr(m['payStatus']),
        payRef: asStr(m['payRef']),
        status: asStr(m['status']),
        refundStatus: asStr(m['refundStatus']),
        cancelReason: asStr(m['cancelReason']),
        handoverHash: asStr(m['handoverHash']),
        handoverOtpId: asStr(m['handoverOtpId']),
        cancelRequested: m['cancelRequested'] == true,
        items: (m['items'] is List)
            ? (m['items'] as List)
                .map((e) => OrderItem.fromMap(asMap(e)))
                .toList()
            : <OrderItem>[],
        sub: asInt(m['sub']),
        discount: asInt(m['discount']),
        pointsUsed: asInt(m['pointsUsed']),
        fee: asInt(m['fee']),
        total: asInt(m['total']),
        pointsEarned: asInt(m['pointsEarned']),
        address:
            m['address'] is Map ? Address.fromMap(asMap(m['address'])) : null,
        rider: m['rider'] is Map ? asMap(m['rider']) : null,
        history: (m['history'] is List)
            ? (m['history'] as List)
                .map((e) => StatusStep.fromMap(asMap(e)))
                .toList()
            : <StatusStep>[],
        createdAt: toDate(m['createdAt']),
      );
}

// ---------------------------------------------------------------- refunds
String refundLabel(String s) =>
    const {
      'requested': 'Requested',
      'approved': 'Approved',
      'rejected': 'Rejected',
      'processing': 'Processing',
      'completed': 'Refund completed',
    }[s] ??
    s;

class Refund {
  final String id,
      orderId,
      uid,
      customerName,
      reason,
      details,
      destMethod,
      destAccount,
      status,
      remarks;
  final int amount;
  final List<StatusStep> history;
  final DateTime createdAt;

  Refund({
    required this.id,
    required this.orderId,
    required this.uid,
    required this.customerName,
    required this.reason,
    required this.details,
    required this.destMethod,
    required this.destAccount,
    required this.status,
    required this.remarks,
    required this.amount,
    required this.history,
    required this.createdAt,
  });

  bool get isOpen =>
      status == 'requested' || status == 'approved' || status == 'processing';

  factory Refund.fromMap(String id, Map<String, dynamic> m) => Refund(
        id: id,
        orderId: asStr(m['orderId']),
        uid: asStr(m['uid']),
        customerName: asStr(m['customerName']),
        reason: asStr(m['reason']),
        details: asStr(m['details']),
        destMethod: asStr(m['destMethod']),
        destAccount: asStr(m['destAccount']),
        status: asStr(m['status']),
        remarks: asStr(m['remarks']),
        amount: asInt(m['amount']),
        history: (m['history'] is List)
            ? (m['history'] as List)
                .map((e) => StatusStep.fromMap(asMap(e)))
                .toList()
            : <StatusStep>[],
        createdAt: toDate(m['createdAt']),
      );
}

// ---------------------------------------------------------------- notifications
class AppNote {
  final String id, to, title, body, type, ref;
  final String titleBn, bodyBn;
  final DateTime createdAt;
  AppNote({
    required this.id,
    required this.to,
    required this.title,
    required this.body,
    this.titleBn = '',
    this.bodyBn = '',
    required this.type,
    required this.ref,
    required this.createdAt,
  });
  factory AppNote.fromMap(String id, Map<String, dynamic> m) => AppNote(
        id: id,
        to: asStr(m['to']),
        title: asStr(m['title']),
        body: asStr(m['body']),
        titleBn: asStr(m['titleBn']),
        bodyBn: asStr(m['bodyBn']),
        type: asStr(m['type']),
        ref: asStr(m['ref']),
        createdAt: toDate(m['createdAt']),
      );
}

// ---------------------------------------------------------------- purchase behaviour
class Insights {
  final int orders, spent, avgBasket;
  final String favCat, segment;
  final List<MapEntry<String, int>> topItems;
  final DateTime? last;
  Insights(
    this.orders,
    this.spent,
    this.avgBasket,
    this.favCat,
    this.segment,
    this.topItems,
    this.last,
  );
}

Insights insightsOf(List<AppOrder> all) {
  final ok = all.where((o) => o.status != 'cancelled').toList();
  final spent = ok.fold<int>(0, (a, o) => a + o.total);
  final catCount = <String, int>{};
  final itemCount = <String, int>{};
  DateTime? last;
  for (final o in ok) {
    if (last == null || o.createdAt.isAfter(last)) last = o.createdAt;
    for (final i in o.items) {
      catCount[i.cat] = (catCount[i.cat] ?? 0) + i.qty;
      itemCount[i.name] = (itemCount[i.name] ?? 0) + i.qty;
    }
  }
  String fav = '-';
  if (catCount.isNotEmpty) {
    final e = catCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    fav = catOf(e.first.key).name;
  }
  final top = itemCount.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  String seg;
  if (ok.isEmpty) {
    seg = 'New (no orders yet)';
  } else if (last != null && DateTime.now().difference(last).inDays > 30) {
    seg = 'At risk (inactive 30+ days)';
  } else if (ok.length >= 5) {
    seg = 'Loyal customer';
  } else if (ok.length >= 2) {
    seg = 'Regular customer';
  } else {
    seg = 'First-time buyer';
  }
  return Insights(
    ok.length,
    spent,
    ok.isEmpty ? 0 : spent ~/ ok.length,
    fav,
    seg,
    top.take(5).toList(),
    last,
  );
}
