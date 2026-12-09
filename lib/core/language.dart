// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'config.dart';

class AppLanguage extends ChangeNotifier {
  static final instance = AppLanguage();
  bool isBangla = false;
  Locale get locale => Locale(isBangla ? 'bn' : 'en');

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    isBangla = prefs.getString('app_language') == 'bn';
    notifyListeners();
  }

  Future<void> setBangla(bool value) async {
    isBangla = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', value ? 'bn' : 'en');
  }

  String digits(Object value) {
    final text = '$value';
    if (!isBangla) return text;
    return text.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)],
    );
  }

  String text(String value) {
    if (!isBangla) return value;
    final exact = banglaStrings[value];
    if (exact != null) return exact;
    for (final rule in _patterns) {
      final match = rule.$1.firstMatch(value);
      if (match != null) return rule.$2(match, this);
    }
    // Money and quantities are safe to localize; product IDs, OTPs and phone
    // numbers deliberately keep their original digits for scanning / entry.
    if (value.startsWith('৳') || RegExp(r'^-?\d+%$').hasMatch(value))
      return digits(value);
    return value;
  }
}

class LanguageScope extends InheritedNotifier<AppLanguage> {
  const LanguageScope({
    super.key,
    required AppLanguage language,
    required super.child,
  }) : super(notifier: language);
}

AppLanguage language(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.notifier ??
    AppLanguage.instance;
String tr(BuildContext context, String text) => language(context).text(text);
String productName(BuildContext context, Product product) {
  if (!language(context).isBangla) return product.fullName;
  final name =
      product.nameBn.isEmpty ? tr(context, product.name) : product.nameBn;
  return product.brand.isEmpty ? name : '${product.brand} $name';
}

String categoryName(BuildContext context, String id) =>
    tr(context, catOf(id).short);
String offerTitle(BuildContext context, Offer offer) =>
    language(context).isBangla && offer.titleBn.isNotEmpty
        ? offer.titleBn
        : tr(context, offer.title);
String offerOccasion(BuildContext context, Offer offer) =>
    language(context).isBangla && offer.occasionBn.isNotEmpty
        ? offer.occasionBn
        : tr(context, offer.occasion);
String offerScope(BuildContext context, Offer offer) => offer.scope == 'all'
    ? tr(context, 'All products')
    : offer.scope == 'cat'
        ? offer.cats.map((id) => categoryName(context, id)).join(', ')
        : '${language(context).digits(offer.pids.length)} ${tr(context, 'selected products')}';

/// A localized Text drop-in keeps existing routes and business logic intact.
class LText extends StatelessWidget {
  const LText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
    this.textDirection,
    this.semanticsLabel,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;
  final TextDirection? textDirection;
  final String? semanticsLabel;
  @override
  Widget build(BuildContext context) => Text(
        tr(context, data),
        style: (style ?? const TextStyle())
            .copyWith(fontFamily: 'NotoSansBengali'),
        textAlign: textAlign,
        overflow: overflow,
        maxLines: maxLines,
        softWrap: softWrap,
        textDirection: textDirection,
        semanticsLabel: semanticsLabel,
      );
}

class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});
  @override
  Widget build(BuildContext context) {
    final lang = language(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(36, 36),
          selectedBackgroundColor: const Color(0xFF007A3D),
          selectedForegroundColor: Colors.white,
          textStyle: const TextStyle(
              fontFamily: 'NotoSansBengali',
              fontSize: 12,
              fontWeight: FontWeight.w700),
        ),
        segments: const [
          ButtonSegment(value: false, label: Text('EN')),
          ButtonSegment(value: true, label: Text('বাংলা')),
        ],
        selected: {lang.isBangla},
        onSelectionChanged: (s) => lang.setBangla(s.first),
      ),
    );
  }
}

final _patterns = <(RegExp, String Function(RegExpMatch, AppLanguage))>[
  (RegExp(r'^(\d+) points$'), (m, l) => '${l.digits(m[1]!)} পয়েন্ট'),
  (RegExp(r'^(\d+) products$'), (m, l) => '${l.digits(m[1]!)}টি পণ্য'),
  (RegExp(r'^Only (\d+) left$'), (m, l) => 'আর ${l.digits(m[1]!)}টি আছে'),
  (RegExp(r'^In stock \((\d+)\)$'), (m, l) => 'মজুত আছে (${l.digits(m[1]!)})'),
  (
    RegExp(r'^Add \((\d+) in cart\)$'),
    (m, l) => 'যোগ করুন (কার্টে ${l.digits(m[1]!)})',
  ),
  (
    RegExp(r'^(\d+) (kg|g|L|ml|pcs|pc)$'),
    (m, l) => '${l.digits(m[1]!)} ${banglaStrings[m[2]] ?? m[2]}',
  ),
  (RegExp(r'^Products \((\d+)\)$'), (m, l) => 'পণ্য (${l.digits(m[1]!)})'),
];

const banglaStrings = <String, String>{
  'No saved products yet': 'এখনও কোনো পণ্য সংরক্ষণ করেননি',
  'Rice & grains': 'চাল ও ডাল',
  'Fish & meat': 'মাছ ও মাংস',
  'Dairy': 'দুধ ও ডিম',
  'Save product': 'পণ্য সংরক্ষণ',
  'Remove from saved': 'সংরক্ষণ থেকে সরান',
  'Saved products': 'পছন্দের পণ্য',
  'Fresh groceries, delivered.': 'তাজা বাজার, আপনার দরজায়।',
  'Enable offer': 'অফার চালু রাখুন',
  'products covered': 'টি পণ্যে প্রযোজ্য',
  'Enter an offer title.': 'অফারের নাম লিখুন।',
  'Enter the occasion.': 'অফারের উপলক্ষ লিখুন।',
  'Discount must be 1-90%.': 'ছাড় ১–৯০ শতাংশ হতে হবে।',
  'End time must be after start time.': 'শেষের সময় শুরুর পরে হতে হবে।',
  'Choose a future end time.': 'ভবিষ্যতের শেষ সময় বাছাই করুন।',
  'Select at least one category.': 'অন্তত একটি ক্যাটাগরি বাছাই করুন।',
  'Select at least one product.': 'অন্তত একটি পণ্য বাছাই করুন।',
  'This offer is not active right now.': 'এই অফারটি এখন চালু নেই।',
  'Add address': 'ঠিকানা যোগ করুন',
  'Saved addresses': 'সংরক্ষিত ঠিকানা',
  'Back to login': 'লগইনে ফিরুন',
  'Clear': 'মুছুন',
  'Closed': 'বন্ধ',
  'Card number': 'কার্ড নম্বর',
  'Name on card': 'কার্ডে থাকা নাম',
  'Expiry (MM/YY)': 'মেয়াদ (মাস/বছর)',
  'Current password': 'বর্তমান পাসওয়ার্ড',
  'New password': 'নতুন পাসওয়ার্ড',
  'Confirm new password': 'নতুন পাসওয়ার্ড নিশ্চিত করুন',
  'Continue shopping': 'কেনাকাটা চালিয়ে যান',
  'Delivered. Thank you!': 'ডেলিভারি সম্পন্ন। ধন্যবাদ!',
  'Email or mobile number': 'ইমেইল বা মোবাইল নম্বর',
  'Mobile number': 'মোবাইল নম্বর',
  'Log in with your email or mobile number':
      'ইমেইল বা মোবাইল নম্বর দিয়ে লগইন করুন',
  'Verify mobile number': 'মোবাইল নম্বর যাচাই করুন',
  'We will send a one-time code (OTP) to verify your mobile number.':
      'মোবাইল নম্বর যাচাই করতে একটি একবার ব্যবহারযোগ্য কোড (OTP) দেওয়া হবে।',
  'I agree to the Terms & Privacy Policy':
      'আমি শর্তাবলি ও গোপনীয়তার নীতিতে সম্মত',
  'House, road, flat': 'বাড়ি, রাস্তা, ফ্ল্যাট',
  'Find': 'খুঁজুন',
  'Message': 'বার্তা',
  'Name, phone or email': 'নাম, মোবাইল বা ইমেইল',
  'No orders yet.': 'এখনও কোনো অর্ডার নেই।',
  'Not in Bazar-Sodai database': 'Bazar-Sodai-এর তালিকায় নেই',
  'Nothing sent yet.': 'এখনও কিছু পাঠানো হয়নি।',
  'Open full-screen tracking': 'পুরো স্ক্রিনে ট্র্যাকিং দেখুন',
  'Open product page': 'পণ্যের পেজ খুলুন',
  'Order ID, customer name or phone': 'অর্ডার আইডি, ক্রেতার নাম বা মোবাইল',
  'Order again': 'আবার অর্ডার করুন',
  'Order placed!': 'অর্ডার হয়েছে!',
  'Point the camera at a product barcode': 'পণ্যের বারকোডের দিকে ক্যামেরা ধরুন',
  'Product barcode': 'পণ্যের বারকোড',
  'Promotional message': 'প্রচারের বার্তা',
  'Receiver mobile': 'গ্রহণকারীর মোবাইল',
  'Receiver name': 'গ্রহণকারীর নাম',
  'Refund request': 'রিফান্ড আবেদন',
  'Request refund': 'রিফান্ড চান',
  'My refunds': 'আমার রিফান্ড',
  'Scan again': 'আবার স্ক্যান করুন',
  'Search name, Product ID or barcode': 'নাম, পণ্যের আইডি বা বারকোড খুঁজুন',
  'Scan this from the other phone to open this product.':
      'পণ্যটি দেখতে অন্য ফোন থেকে এই বারকোড স্ক্যান করুন।',
  'Step 1: load the product catalogue': 'ধাপ ১: পণ্যের ক্যাটালগ লোড করুন',
  'Title': 'শিরোনাম',
  'Track my order': 'আমার অর্ডার ট্র্যাক করুন',
  'Wallet number to receive refund': 'রিফান্ড পাওয়ার ওয়ালেট নম্বর',
  'Customer history & behaviour': 'ক্রেতার ইতিহাস ও কেনাকাটার তথ্য',
  'Note to customer (required to reject)':
      'ক্রেতার জন্য বার্তা (প্রত্যাখ্যানে আবশ্যক)',
  'The rider location will appear here as soon as the store starts the trip.':
      'ডেলিভারি শুরু হলে রাইডারের অবস্থান এখানে দেখা যাবে।',
  'The store phone got your order instantly. You will see every update here live.':
      'দোকানে আপনার অর্ডার পৌঁছেছে। সব আপডেট এখানে সরাসরি দেখা যাবে।',
  'A product in your cart is no longer sold.':
      'কার্টের একটি পণ্য এখন আর বিক্রি হচ্ছে না।',
  'typing...': 'লিখছে...',
  'Home': 'হোম',
  'Shop': 'শপ',
  'Scan': 'স্ক্যান',
  'Cart': 'কার্ট',
  'Account': 'অ্যাকাউন্ট',
  'Dashboard': 'ড্যাশবোর্ড',
  'Admin dashboard': 'অ্যাডমিন ড্যাশবোর্ড',
  'Overview': 'সারসংক্ষেপ',
  'Orders': 'অর্ডার',
  'Products': 'পণ্য',
  'Refunds': 'রিফান্ড',
  'More': 'আরও',
  'Offers': 'অফার',
  'Notifications': 'নোটিফিকেশন',
  'Language': 'ভাষা',
  'Search groceries...': 'পণ্য খুঁজুন...',
  'Deliver to': 'ডেলিভারি ঠিকানা',
  'Add a delivery address': 'ডেলিভারি ঠিকানা যোগ করুন',
  'Good morning': 'শুভ সকাল',
  'Good afternoon': 'শুভ অপরাহ্ণ',
  'Good evening': 'শুভ সন্ধ্যা',
  'Fresh picks for you': 'আপনার জন্য তাজা পণ্য',
  'Popular now': 'জনপ্রিয় পণ্য',
  'Categories': 'ক্যাটাগরি',
  'View all': 'সব দেখুন',
  'See all': 'সব দেখুন',
  'Buy again': 'আবার কিনুন',
  'Deals for you': 'আপনার জন্য অফার',
  'Dhamaka deals': 'ধামাকা অফার',
  'Fruits & Veg': 'ফল ও সবজি',
  'Fruits & Vegetables': 'ফল ও সবজি',
  'Vegetables': 'সবজি',
  'Meat & Fish': 'মাছ ও মাংস',
  'Dairy & Eggs': 'দুধ ও ডিম',
  'Snacks': 'নাশতা',
  'Snacks & Bakery': 'নাশতা ও বেকারি',
  'Beverages': 'পানীয়',
  'Rice & Grains': 'চাল ও ডাল',
  'Rice, Oil & Staples': 'চাল, তেল ও নিত্যপণ্য',
  'Personal Care': 'ব্যক্তিগত পরিচর্যা',
  'Household': 'গৃহস্থালি',
  'All': 'সব',
  'Deals': 'অফার',
  'All products': 'সব পণ্য',
  'selected products': 'নির্বাচিত পণ্য',
  'Add': 'যোগ করুন',
  'Add to cart': 'কার্টে যোগ করুন',
  'Out of stock': 'স্টক নেই',
  'Search name, brand, Product ID, barcode':
      'নাম, ব্র্যান্ড, পণ্যের আইডি বা বারকোড খুঁজুন',
  'Search products, Product ID or barcode': 'পণ্য, আইডি বা বারকোড খুঁজুন',
  'Nothing found': 'কোনো পণ্য পাওয়া যায়নি',
  'No products yet': 'এখনও পণ্য নেই',
  'Need a hand with your list?': 'বাজারের তালিকা বানাতে চান?',
  'Ask Bazar-Sodai AI': 'AI সহায়তা নিন',
  'Bazar-Sodai AI Assistant': 'Bazar-Sodai AI সহায়তা',
  'AI assistant': 'AI সহায়তা',
  'Ends in': 'শেষ হবে',
  'Starts': 'শুরু',
  'Ends': 'শেষ',
  'Live': 'চলছে',
  'Scheduled': 'নির্ধারিত',
  'Ended': 'শেষ হয়েছে',
  'Shop offers': 'অফার দেখুন',
  'Special Offer': 'বিশেষ অফার',
  'Year End': 'বছর শেষ',
  'Year End Offer': 'বছর শেষের অফার',
  'Eid': 'ঈদ',
  'Ramadan': 'রমজান',
  'Pohela Boishakh': 'পহেলা বৈশাখ',
  'Weekend': 'সাপ্তাহিক ছুটি',
  'Anniversary': 'প্রতিষ্ঠাবার্ষিকী',
  'Winter Sale': 'শীতকালীন অফার',
  'Other': 'অন্যান্য',
  'Offer studio': 'অফার স্টুডিও',
  'Create offers your customers will see': 'ক্রেতাদের জন্য অফার তৈরি করুন',
  'New offer': 'নতুন অফার',
  'Edit offer': 'অফার সম্পাদনা',
  'Offer title': 'অফারের নাম',
  'Offer name · English': 'অফারের নাম · ইংরেজি',
  'Occasion': 'উপলক্ষ',
  'Custom occasion · English': 'উপলক্ষ · ইংরেজি',
  'Discount %': 'ছাড় %',
  'Applies to': 'যেসব পণ্যে প্রযোজ্য',
  'Selected products': 'নির্দিষ্ট পণ্য',
  'Select categories': 'ক্যাটাগরি নির্বাচন করুন',
  'Select products': 'পণ্য নির্বাচন করুন',
  'Search products': 'পণ্য খুঁজুন',
  'Start now': 'এখনই শুরু',
  'Choose date & time': 'তারিখ ও সময় নির্বাচন',
  'Campaign banner': 'অফারের ব্যানার',
  'Customer visibility': 'ক্রেতাদের কাছে প্রদর্শন',
  'Show on home': 'হোমে দেখান',
  'Notify customers': 'ক্রেতাদের জানান',
  'Customer preview': 'ক্রেতারা যেমন দেখবেন',
  'Save changes': 'পরিবর্তন সেভ করুন',
  'Publish offer': 'অফার প্রকাশ করুন',
  'End offer': 'অফার বন্ধ করুন',
  'End offer now?': 'এখনই অফার বন্ধ করবেন?',
  'End now': 'বন্ধ করুন',
  'Edit': 'সম্পাদনা',
  'No offers yet': 'এখনও অফার নেই',
  'Create your first offer': 'প্রথম অফার তৈরি করুন',
  'Customers see this offer on Home.': 'ক্রেতারা হোমপেজে এই অফার দেখতে পাবেন।',
  'Hidden from Home; discount still applies.':
      'হোমপেজে লুকানো; ছাড় প্রযোজ্য থাকবে।',
  'Pick one or more categories.': 'এক বা একাধিক ক্যাটাগরি বাছাই করুন।',
  'Pick one or more products.': 'এক বা একাধিক পণ্য বাছাই করুন।',
  'The best eligible price applies. Offers do not stack.':
      'প্রযোজ্য সর্বনিম্ন দাম নেওয়া হবে। একাধিক ছাড় যোগ হবে না।',
  'Offer saved.': 'অফার সেভ হয়েছে।',
  'Offer ended.': 'অফার বন্ধ হয়েছে।',
  'Add product': 'পণ্য যোগ করুন',
  'Edit product': 'পণ্য সম্পাদনা',
  'Product photo': 'পণ্যের ছবি',
  'Choose photo': 'ছবি বাছাই করুন',
  'Gallery': 'গ্যালারি',
  'Camera': 'ক্যামেরা',
  'Remove': 'সরান',
  'Change': 'পরিবর্তন',
  'Photo selected': 'ছবি বাছাই হয়েছে',
  'Image URL (optional)': 'ছবির লিংক (ঐচ্ছিক)',
  'Paste an HTTPS image link': 'HTTPS ছবির লিংক দিন',
  'Brand (optional)': 'ব্র্যান্ড (ঐচ্ছিক)',
  'Product name': 'পণ্যের নাম',
  'Category': 'ক্যাটাগরি',
  'Unit (1 kg, 500 ml)': 'পরিমাণ (1 kg, 500 ml)',
  'Price ৳': 'দাম ৳',
  'Sale price ৳ (optional)': 'ছাড়ের দাম ৳ (ঐচ্ছিক)',
  'Stock quantity': 'স্টকের পরিমাণ',
  'Description': 'বিবরণ',
  'Search keywords (space separated, Bangla ok)': 'সার্চের শব্দ (বাংলাও চলবে)',
  'Name, Product ID or barcode': 'নাম, পণ্যের আইডি বা বারকোড',
  'Product ID': 'পণ্যের আইডি',
  'Barcode': 'বারকোড',
  'Barcode labels': 'বারকোড লেবেল',
  'Scan to edit': 'স্ক্যান করে সম্পাদনা',
  'Generate new barcode': 'নতুন বারকোড তৈরি',
  'Low stock only': 'শুধু কম স্টক',
  'Delete': 'মুছুন',
  'Product ID & barcode': 'পণ্যের আইডি ও বারকোড',
  'About this product': 'পণ্যের বিবরণ',
  'Product not found': 'পণ্য পাওয়া যায়নি',
  'It may have been removed by the store.':
      'দোকান থেকে পণ্যটি সরানো হয়ে থাকতে পারে।',
  'kg': 'কেজি',
  'g': 'গ্রাম',
  'L': 'লিটার',
  'ml': 'মিলি',
  'pcs': 'টি',
  'pc': 'টি',
  'Fresh Tomato': 'তাজা টমেটো',
  'Tomato': 'টমেটো',
  'Potato (Diamond)': 'ডায়মন্ড আলু',
  'Deshi Onion': 'দেশি পেঁয়াজ',
  'Sagor Banana': 'সাগর কলা',
  'Fuji Apple': 'ফুজি আপেল',
  'Green Chilli': 'কাঁচা মরিচ',
  'Broiler Chicken (Skin-on)': 'ব্রয়লার মুরগি',
  'Rui Fish (Cut)': 'কাটা রুই মাছ',
  'Beef (Bone-in)': 'হাড়সহ গরুর মাংস',
  'Hilsa (Ilish) 900 g-1 kg': 'ইলিশ ৯০০ গ্রাম–১ কেজি',
  'Pasteurized Liquid Milk': 'পাস্তুরিত তরল দুধ',
  'Farm Fresh Brown Eggs': 'তাজা বাদামি ডিম',
  'Full Cream Milk Powder': 'পূর্ণ চর্বিযুক্ত গুঁড়া দুধ',
  'Sweet Curd (Mishti Doi)': 'মিষ্টি দই',
  'Sandwich Bread': 'স্যান্ডউইচ পাউরুটি',
  'Energy Plus Biscuit': 'এনার্জি প্লাস বিস্কুট',
  'Mr. Noodles Magic Masala (8 pack)': 'মিস্টার নুডলস ম্যাজিক মসলা (৮ প্যাক)',
  'Drinking Water': 'খাবার পানি',
  'Frooto Mango Juice': 'ফ্রুটো আমের জুস',
  'Mirzapore Best Leaf Tea': 'মির্জাপুর চা',
  'Classic Instant Coffee': 'ইনস্ট্যান্ট কফি',
  'Miniket Rice (Premium)': 'প্রিমিয়াম মিনিকেট চাল',
  'Chinigura Aromatic Rice': 'চিনিগুঁড়া চাল',
  'Masoor Dal (Red Lentil)': 'মসুর ডাল',
  'Refined Sugar': 'চিনি',
  'Fortified Soybean Oil': 'সয়াবিন তেল',
  'Pure Mustard Oil': 'খাঁটি সরিষার তেল',
  'Atta (Whole Wheat Flour)': 'আটা',
  'Pure Salt': 'লবণ',
  'Turmeric Powder': 'হলুদ গুঁড়া',
  'Soft Touch Beauty Soap': 'সফট টাচ সাবান',
  'Thick & Long Shampoo': 'থিক অ্যান্ড লং শ্যাম্পু',
  'Germicheck Toothpaste': 'জার্মিচেক টুথপেস্ট',
  'Original Handwash': 'অরিজিনাল হ্যান্ডওয়াশ',
  'Dishwashing Liquid': 'বাসন ধোয়ার তরল',
  'Washing Powder': 'কাপড় ধোয়ার গুঁড়া',
  'Power Plus Toilet Cleaner': 'পাওয়ার প্লাস টয়লেট ক্লিনার',
  'Aerosol Insect Spray': 'অ্যারোসল কীটনাশক',
  'Login': 'লগইন',
  'Log in': 'লগইন',
  'Welcome back': 'স্বাগতম',
  'Welcome back!': 'স্বাগতম!',
  'Welcome Back': 'স্বাগতম',
  'Email or phone': 'ইমেইল বা মোবাইল',
  'Password': 'পাসওয়ার্ড',
  'Email': 'ইমেইল',
  'Phone': 'মোবাইল',
  'Phone number': 'মোবাইল নম্বর',
  'Full name': 'পূর্ণ নাম',
  'Confirm password': 'পাসওয়ার্ড নিশ্চিত করুন',
  'Forgot password?': 'পাসওয়ার্ড ভুলে গেছেন?',
  'Create a new account': 'নতুন অ্যাকাউন্ট খুলুন',
  'Create account': 'অ্যাকাউন্ট খুলুন',
  'Register': 'নিবন্ধন',
  'Sign up': 'সাইন আপ',
  'Already have an account? Log in': 'অ্যাকাউন্ট আছে? লগইন করুন',
  'Reset password': 'পাসওয়ার্ড পরিবর্তন',
  'Send reset email': 'রিসেট ইমেইল পাঠান',
  'Verify': 'যাচাই করুন',
  'Verify account': 'অ্যাকাউন্ট যাচাই',
  'Resend code': 'আবার কোড পাঠান',
  'Continue': 'চালিয়ে যান',
  'Next': 'পরবর্তী',
  'Skip': 'এড়িয়ে যান',
  'Get started': 'শুরু করুন',
  'Smart shopping, live': 'সহজ কেনাকাটা, সরাসরি আপডেট',
  'Scan any product': 'যেকোনো পণ্য স্ক্যান করুন',
  'Live delivery tracking': 'সরাসরি ডেলিভারি ট্র্যাকিং',
  'Dhamaka offers & points': 'ধামাকা অফার ও পয়েন্ট',
  'My orders': 'আমার অর্ডার',
  'My addresses': 'আমার ঠিকানা',
  'Addresses': 'ঠিকানা',
  'My shopping insights': 'আমার কেনাকাটার তথ্য',
  'Total spent': 'মোট খরচ',
  'Average basket': 'গড় কেনাকাটা',
  'Favourite category': 'পছন্দের ক্যাটাগরি',
  'Most bought': 'সবচেয়ে বেশি কেনা',
  'Last order': 'শেষ অর্ডার',
  'Change password': 'পাসওয়ার্ড পরিবর্তন',
  'Log out': 'লগআউট',
  'Log out?': 'লগআউট করবেন?',
  'Cancel': 'বাতিল',
  'Save': 'সেভ করুন',
  'Confirm': 'নিশ্চিত করুন',
  'Close': 'বন্ধ করুন',
  'Checkout': 'চেকআউট',
  'Your cart': 'আপনার কার্ট',
  'Your cart is empty': 'আপনার কার্ট খালি',
  'Start shopping': 'কেনাকাটা শুরু করুন',
  'Subtotal': 'পণ্যের মোট দাম',
  'Discount': 'ছাড়',
  'Delivery fee': 'ডেলিভারি চার্জ',
  'Total': 'সর্বমোট',
  'Free': 'ফ্রি',
  'Place order': 'অর্ডার করুন',
  'Home delivery': 'হোম ডেলিভারি',
  'Store pickup': 'দোকান থেকে সংগ্রহ',
  'Delivery address': 'ডেলিভারি ঠিকানা',
  'Payment': 'পেমেন্ট',
  'Payment method': 'পেমেন্ট পদ্ধতি',
  'Cash on Delivery': 'ক্যাশ অন ডেলিভারি',
  'Pay at counter': 'কাউন্টারে পরিশোধ',
  'Order placed': 'অর্ডার হয়েছে',
  'Confirmed': 'নিশ্চিত হয়েছে',
  'Packed': 'প্যাক হয়েছে',
  'Out for delivery': 'ডেলিভারির পথে',
  'Delivered': 'ডেলিভারি সম্পন্ন',
  'Ready for pickup': 'সংগ্রহের জন্য প্রস্তুত',
  'Collected': 'সংগ্রহ করা হয়েছে',
  'Cancelled': 'বাতিল হয়েছে',
  'Track order': 'অর্ডার ট্র্যাক করুন',
  'Request a refund': 'রিফান্ড চান',
  'Refund requested': 'রিফান্ড চাওয়া হয়েছে',
  'New orders': 'নতুন অর্ডার',
  'Active orders': 'চলমান অর্ডার',
  "Today's orders": 'আজকের অর্ডার',
  'Revenue (completed)': 'সম্পন্ন অর্ডারের আয়',
  'Refund requests': 'রিফান্ডের আবেদন',
  'Customers': 'ক্রেতা',
  'Quick actions': 'দ্রুত কাজ',
  'Dhamaka offer': 'ধামাকা অফার',
  'Dhamaka offers': 'ধামাকা অফার',
  'Send promotion': 'প্রচার পাঠান',
  'Scan product': 'পণ্য স্ক্যান',
  'Top sellers': 'বেশি বিক্রি',
  'Catalogue tools': 'ক্যাটালগ টুল',
  'Promotional notification': 'প্রচারের নোটিফিকেশন',
  'Customers & purchase behaviour': 'ক্রেতা ও কেনাকাটার তথ্য',
};
