// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

class AppConfig {
  /// Accounts with these emails become ADMIN automatically (also used in firestore.rules).
  static const adminEmails = <String>['admin@shwapno.com'];
  static const deliveryFee = 60;
  static const freeDeliveryAt = 1000;
  static const takaPerPoint = 100; // earn 1 point for every ৳100 spent
  static const maxRedeemPct =
      10; // points can pay max 10% of an order (1 point = ৳1)
  static const otpMinutes = 5;
  static const otpTries = 3;
  static const riderKmh = 20.0;
  static const barcodePrefix =
      '894100000'; // 9 digits + 3 digit item no. + check digit = EAN-13

  static bool isAdminEmail(String? e) =>
      e != null && adminEmails.contains(e.trim().toLowerCase());
}

class Cat {
  final String id, name, short;
  final IconData icon;
  final Color tint, ink;
  const Cat(this.id, this.name, this.short, this.icon, this.tint, this.ink);
}

const cats = <Cat>[
  Cat(
    'veg',
    'Fruits & Vegetables',
    'Fruits & Veg',
    Icons.eco,
    Color(0xFFE6F4E8),
    Color(0xFF1F5A33),
  ),
  Cat(
    'meat',
    'Meat & Fish',
    'Meat & Fish',
    Icons.set_meal,
    Color(0xFFFCE9E7),
    Color(0xFF7A2A22),
  ),
  Cat(
    'dairy',
    'Dairy & Eggs',
    'Dairy & Eggs',
    Icons.egg,
    Color(0xFFE4EFFB),
    Color(0xFF1F3F70),
  ),
  Cat(
    'snacks',
    'Snacks & Bakery',
    'Snacks',
    Icons.cookie,
    Color(0xFFFFF0DC),
    Color(0xFF7A4A12),
  ),
  Cat(
    'bev',
    'Beverages',
    'Beverages',
    Icons.local_drink,
    Color(0xFFF1E7F6),
    Color(0xFF5A2A70),
  ),
  Cat(
    'rice',
    'Rice, Oil & Staples',
    'Rice & Grains',
    Icons.rice_bowl,
    Color(0xFFFFF6D9),
    Color(0xFF6E5310),
  ),
  Cat(
    'care',
    'Personal Care',
    'Personal Care',
    Icons.spa,
    Color(0xFFE0F4F4),
    Color(0xFF145656),
  ),
  Cat(
    'home',
    'Household Items',
    'Household',
    Icons.cleaning_services,
    Color(0xFFECEFF2),
    Color(0xFF3A4652),
  ),
];

Cat catOf(String id) =>
    cats.firstWhere((c) => c.id == id, orElse: () => cats.last);

class Branch {
  final String name;
  final LatLng pos;
  Branch(this.name, this.pos);
}

final branches = <Branch>[
  Branch('Gulshan 2', LatLng(23.7949, 90.4143)),
  Branch('Dhanmondi 27', LatLng(23.7533, 90.3747)),
  Branch('Mirpur 10', LatLng(23.8069, 90.3687)),
  Branch('Uttara Sector 7', LatLng(23.8697, 90.3926)),
  Branch('Banani 11', LatLng(23.7937, 90.4066)),
  Branch('Mohammadpur Town Hall', LatLng(23.7593, 90.3622)),
];

Branch branchOf(String name) =>
    branches.firstWhere((b) => b.name == name, orElse: () => branches[1]);

/// Approximate centre points of Dhaka areas (used when the customer does not share GPS).
final areas = <String, LatLng>{
  'Dhanmondi': LatLng(23.7465, 90.3760),
  'Gulshan': LatLng(23.7925, 90.4078),
  'Banani': LatLng(23.7940, 90.4043),
  'Mirpur': LatLng(23.8069, 90.3687),
  'Uttara': LatLng(23.8759, 90.3795),
  'Mohammadpur': LatLng(23.7662, 90.3589),
  'Motijheel': LatLng(23.7330, 90.4172),
  'Bashundhara': LatLng(23.8191, 90.4526),
  'Badda': LatLng(23.7806, 90.4261),
  'Farmgate': LatLng(23.7561, 90.3872),
  'Mohakhali': LatLng(23.7781, 90.4053),
  'Tejgaon': LatLng(23.7637, 90.3925),
  'Khilgaon': LatLng(23.7517, 90.4253),
  'Rampura': LatLng(23.7612, 90.4205),
  'Lalbagh': LatLng(23.7190, 90.3880),
};

const deliverySlots = [
  'Within 2 hours',
  'Today, 6:00-8:00 PM',
  'Tomorrow, 10:00 AM-12:00 PM',
  'Tomorrow, 4:00-6:00 PM',
];
const pickupTimes = [
  'Within 1 hour',
  'Today, 6:00 PM',
  'Today, 9:00 PM',
  'Tomorrow, 11:00 AM',
];
