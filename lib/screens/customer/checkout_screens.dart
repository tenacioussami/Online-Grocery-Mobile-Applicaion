// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language.dart';

import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/repo.dart';
import '../../state/cart.dart';
import '../../state/catalog.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import 'account_screens.dart';
import 'order_screens.dart';
import 'product_screens.dart';
import 'shell.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key, this.asTab = false});
  final bool asTab;
  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final cat = context.watch<Catalog>();
    final lines = cart.lines(cat);
    final missing =
        cart.items.keys.where((id) => cat.byId(id) == null).toList();
    final problems = <String>[];
    for (final l in lines) {
      final p = cat.byId(l.pid)!;
      if (p.stock <= 0) {
        problems.add('${p.fullName} is out of stock');
      } else if (l.qty > p.stock) {
        problems.add('Only ${p.stock} left of ${p.fullName}');
      }
    }
    final bill = makeBill(lines, delivery: true);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !asTab,
        title: LText('My cart (${cart.count})'),
        actions: [
          if (cart.count > 0)
            TextButton(
              onPressed: () async {
                if (await confirmDialog(
                  context,
                  'Clear cart?',
                  'Remove all items from your cart?',
                  ok: 'Clear',
                  danger: true,
                )) await cart.clear();
              },
              child: const LText('Clear'),
            ),
        ],
      ),
      body: cart.count == 0
          ? EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              subtitle: 'Add products from the shop or scan a barcode.',
              action: 'Start shopping',
              onAction: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                customerTab.value = 1;
              },
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final id in missing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Box(
                      child: Row(
                        children: [
                          const Expanded(
                            child: LText(
                              'A product in your cart is no longer sold.',
                              style: TextStyle(color: kRed),
                            ),
                          ),
                          TextButton(
                            onPressed: () => cart.setQty(id, 0),
                            child: const LText('Remove'),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final l in lines) _CartLine(line: l),
                if (problems.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Note(
                    problems.join('\n'),
                    icon: Icons.warning_amber,
                    color: kRed,
                    bg: kRedLight,
                  ),
                ],
                const SizedBox(height: 10),
                Box(
                  child: BillBox(
                    sub: bill.sub,
                    discount: bill.discount,
                    fee: bill.fee,
                    points: 0,
                    total: bill.total,
                  ),
                ),
                const SizedBox(height: 8),
                if (bill.fee > 0)
                  Note(
                    'Add ${money(AppConfig.freeDeliveryAt - bill.net)} more for FREE delivery. Store pickup is always free.',
                    icon: Icons.local_shipping_outlined,
                  ),
                const SizedBox(height: 90),
              ],
            ),
      bottomNavigationBar: cart.count == 0
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed:
                      problems.isEmpty && missing.isEmpty && lines.isNotEmpty
                          ? () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CheckoutScreen(),
                                ),
                              )
                          : null,
                  child: LText('Checkout · ${money(bill.net)}'),
                ),
              ),
            ),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({required this.line});
  final OrderItem line;
  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    final cart = context.read<CartState>();
    final p = cat.byId(line.pid)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        onTap: () => openProduct(context, p.id),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ProductThumb(p, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    p.fullName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  LText(
                    '${p.unit} · ${money(line.finalPrice)} each',
                    style: const TextStyle(color: kMuted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  LText(
                    money(line.lineTotal),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            QtyStepper(
              qty: line.qty,
              onMinus: () => cart.setQty(p.id, line.qty - 1),
              onPlus: line.qty < p.stock
                  ? () => cart.setQty(p.id, line.qty + 1)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String type = 'delivery';
  int addr = 0;
  String slot = deliverySlots.first;
  String branch = branches[1].name;
  String ptime = pickupTimes.first;
  bool usePoints = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final cat = context.watch<Catalog>();
    final cart = context.watch<CartState>();
    final user = s.user!;
    final lines = cart.lines(cat);
    final delivery = type == 'delivery';
    final canPts = maxRedeem(
      makeBill(lines, delivery: delivery).net,
      user.points,
    );
    final bill = makeBill(
      lines,
      delivery: delivery,
      points: usePoints ? canPts : 0,
    );
    if (addr >= user.addresses.length) addr = 0;
    final address = user.addresses.isEmpty ? null : user.addresses[addr];
    final nearest = address == null
        ? null
        : (branches.toList()
              ..sort(
                (a, b) =>
                    km(address.pos, a.pos).compareTo(km(address.pos, b.pos)),
              ))
            .first;

    return Scaffold(
      appBar: AppBar(title: const LText('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'delivery',
                icon: Icon(Icons.delivery_dining),
                label: LText('Home delivery'),
              ),
              ButtonSegment(
                value: 'pickup',
                icon: Icon(Icons.storefront),
                label: LText('Store pickup'),
              ),
            ],
            selected: {type},
            onSelectionChanged: (v) => setState(() => type = v.first),
          ),
          if (delivery) ...[
            SectionHeader(
              'Delivery address',
              action: 'Add new',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddressFormScreen()),
              ),
            ),
            if (user.addresses.isEmpty)
              Box(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddressFormScreen()),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add_location_alt, color: kGreen),
                    SizedBox(width: 10),
                    LText(
                      'Add a delivery address',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            for (var i = 0; i < user.addresses.length; i++)
              SelectTile(
                selected: i == addr,
                icon: Icons.location_on_outlined,
                title: '${user.addresses[i].label} · ${user.addresses[i].name}',
                subtitle:
                    '${user.addresses[i].oneLine}\n${user.addresses[i].phone}',
                onTap: () => setState(() => addr = i),
              ),
            if (nearest != null)
              Note(
                'Will be delivered from Bazar-Sodai ${nearest.name} (${km(address!.pos, nearest.pos).toStringAsFixed(1)} km away).',
                icon: Icons.storefront,
              ),
            const SectionHeader('Delivery time'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in deliverySlots)
                  ChoiceChip(
                    label: LText(t),
                    selected: slot == t,
                    onSelected: (_) => setState(() => slot = t),
                  ),
              ],
            ),
          ] else ...[
            const SectionHeader('Pickup branch'),
            for (final b in branches)
              SelectTile(
                selected: branch == b.name,
                icon: Icons.storefront,
                title: 'Bazar-Sodai ${b.name}',
                onTap: () => setState(() => branch = b.name),
              ),
            const SectionHeader('Pickup time'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in pickupTimes)
                  ChoiceChip(
                    label: LText(t),
                    selected: ptime == t,
                    onSelected: (_) => setState(() => ptime = t),
                  ),
              ],
            ),
          ],
          const SectionHeader('Loyalty points'),
          Box(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: SwitchListTile(
              value: usePoints && canPts > 0,
              onChanged:
                  canPts > 0 ? (v) => setState(() => usePoints = v) : null,
              title: LText('Use ${canPts > 0 ? canPts : 0} points'),
              subtitle: LText(
                canPts > 0
                    ? 'You have ${user.points} points. Save ${money(canPts)} (max ${AppConfig.maxRedeemPct}% of order).'
                    : 'You have ${user.points} points. Earn 1 point per ৳${AppConfig.takaPerPoint}.',
              ),
            ),
          ),
          const SectionHeader('Order summary'),
          Box(
            child: Column(
              children: [
                for (final l in lines)
                  InfoRow('${l.qty} x ${l.name}', money(l.lineTotal)),
                const Divider(height: 18),
                BillBox(
                  sub: bill.sub,
                  discount: bill.discount,
                  fee: bill.fee,
                  points: bill.points,
                  total: bill.total,
                  delivery: delivery,
                ),
              ],
            ),
          ),
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: lines.isEmpty || (delivery && address == null)
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PaymentScreen(
                          draft: OrderDraft(
                            type: type,
                            address: delivery ? address : null,
                            slot: delivery ? slot : ptime,
                            branch: delivery ? nearest!.name : branch,
                            items: lines,
                            bill: bill,
                          ),
                        ),
                      ),
                    ),
            child: LText(
              delivery && address == null
                  ? 'Add an address to continue'
                  : 'Continue to payment · ${money(bill.total)}',
            ),
          ),
        ),
      ),
    );
  }
}

class OrderDraft {
  final String type, slot, branch;
  final Address? address;
  final List<OrderItem> items;
  final Bill bill;
  OrderDraft({
    required this.type,
    required this.address,
    required this.slot,
    required this.branch,
    required this.items,
    required this.bill,
  });
}

/// DEMO payment gateway - no real money moves. bKash / Nagad use a random OTP + PIN,
/// cards are checked with the Luhn algorithm. SSLCommerz sandbox can replace this later.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.draft});
  final OrderDraft draft;
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late String method = widget.draft.type == 'delivery' ? 'cod' : 'counter';
  final wallet = TextEditingController(),
      otp = TextEditingController(),
      pin = TextEditingController();
  final card = TextEditingController(),
      exp = TextEditingController(),
      cvv = TextEditingController(),
      holder = TextEditingController();
  String? otpId;

  @override
  void initState() {
    super.initState();
    wallet.text = context.read<Session>().user?.phone ?? '';
  }

  Future<void> _place(String payStatus, String ref) async {
    final s = context.read<Session>();
    final d = widget.draft;
    final id = await Repo.placeOrder(
      user: s.user!,
      items: d.items,
      type: d.type,
      address: d.address,
      slot: d.slot,
      branch: d.branch,
      sub: d.bill.sub,
      discount: d.bill.discount,
      fee: d.bill.fee,
      pointsUsed: d.bill.points,
      total: d.bill.total,
      payMethod: method,
      payStatus: payStatus,
      payRef: ref,
    );
    if (!mounted) return;
    await context.read<CartState>().clear();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => OrderDoneScreen(id: id)),
      (r) => r.isFirst,
    );
  }

  Future<void> _pay() async {
    if (method == 'cod' || method == 'counter') return _place('due', '');
    if (method == 'bkash' || method == 'nagad') {
      if (validatePhone(wallet.text) != null)
        throw AppException('Enter a valid ${payLabel(method)} account number.');
      if (otpId == null) throw AppException('Tap "Send OTP" first.');
      if (!RegExp(r'^\d{4,5}$').hasMatch(pin.text))
        throw AppException('Enter your ${payLabel(method)} PIN (4-5 digits).');
      await Repo.verifyOtp(otpId!, otp.text);
      return _place(
        'demo_paid',
        '${randomRef(method == 'bkash' ? 'BK-' : 'NG-')} (${maskPhone(wallet.text)})',
      );
    }
    // card
    if (!luhn(card.text))
      throw AppException(
        'Card number is not valid. Demo test card: 4242 4242 4242 4242',
      );
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(exp.text.trim());
    if (m == null) throw AppException('Expiry must be MM/YY.');
    final mm = int.parse(m.group(1)!), yy = 2000 + int.parse(m.group(2)!);
    if (mm < 1 || mm > 12 || DateTime(yy, mm + 1).isBefore(DateTime.now()))
      throw AppException('Card is expired.');
    if (!RegExp(r'^\d{3,4}$').hasMatch(cvv.text))
      throw AppException('CVV must be 3 digits.');
    if (holder.text.trim().length < 2)
      throw AppException('Enter the name on the card.');
    final digits = card.text.replaceAll(RegExp(r'\D'), '');
    return _place(
      'demo_paid',
      '${randomRef('CARD-')} (**** ${digits.substring(digits.length - 4)})',
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final s = context.watch<Session>();
    final methods = [
      if (d.type == 'delivery')
        (
          'cod',
          'Cash on Delivery',
          'Pay the rider when you receive',
          Icons.payments_outlined,
        )
      else
        (
          'counter',
          'Pay at counter',
          'Pay when you collect',
          Icons.point_of_sale,
        ),
      (
        'bkash',
        'bKash',
        'Demo wallet payment with OTP + PIN',
        Icons.account_balance_wallet_outlined,
      ),
      (
        'nagad',
        'Nagad',
        'Demo wallet payment with OTP + PIN',
        Icons.account_balance_wallet_outlined,
      ),
      (
        'card',
        'Debit / Credit card',
        'Visa, Mastercard (demo check)',
        Icons.credit_card,
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const LText('Payment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Box(child: InfoRow('Amount to pay', money(d.bill.total), bold: true)),
          const SizedBox(height: 10),
          const Note(
            'DEMO payment: no real money is charged. A real gateway (SSLCommerz sandbox) can be connected later from a secure server.',
            icon: Icons.shield_outlined,
            color: kAmber,
            bg: kAmberLight,
          ),
          const SectionHeader('Choose payment method'),
          for (final m in methods)
            SelectTile(
              selected: method == m.$1,
              icon: m.$4,
              title: m.$2,
              subtitle: m.$3,
              onTap: () => setState(() {
                method = m.$1;
                otpId = null;
                otp.clear();
              }),
            ),
          if (method == 'bkash' || method == 'nagad') ...[
            const SizedBox(height: 6),
            TextField(
              controller: wallet,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: tr(context, '${payLabel(method)} account number'),
                prefixIcon: const Icon(Icons.phone_android),
              ),
            ),
            const SizedBox(height: 10),
            BusyButton(
              outlined: true,
              icon: Icons.sms_outlined,
              label: otpId == null ? 'Send OTP' : 'Resend OTP',
              onPressed: () async {
                if (validatePhone(wallet.text) != null)
                  throw AppException('Enter a valid 11-digit account number.');
                final o = await Repo.createOtp(uid: s.uid, purpose: 'wallet');
                setState(() => otpId = o.id);
                if (context.mounted)
                  showSms(
                    context,
                    '${payLabel(method)} (demo)',
                    'Your verification code is ${o.code}. Amount ${money(d.bill.total)} to BAZAR-SODAI.',
                  );
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: otp,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: tr(context, 'OTP code'),
                counterText: '',
                prefixIcon: Icon(Icons.password),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 5,
              decoration: InputDecoration(
                labelText: tr(context, 'PIN'),
                counterText: '',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
          ],
          if (method == 'card') ...[
            const SizedBox(height: 6),
            TextField(
              controller: card,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr(context, 'Card number'),
                hintText: tr(context, '4242 4242 4242 4242'),
                prefixIcon: Icon(Icons.credit_card),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: exp,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Expiry (MM/YY)'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: cvv,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    decoration: InputDecoration(
                      labelText: tr(context, 'CVV'),
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: holder,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr(context, 'Name on card'),
              ),
            ),
          ],
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: BusyButton(
            icon: Icons.lock,
            label: method == 'cod' || method == 'counter'
                ? 'Place order · ${money(d.bill.total)}'
                : 'Pay ${money(d.bill.total)}',
            onPressed: _pay,
          ),
        ),
      ),
    );
  }
}

class OrderDoneScreen extends StatelessWidget {
  const OrderDoneScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                const CircleAvatar(
                  radius: 52,
                  backgroundColor: kGreenLight,
                  child: Icon(Icons.check_rounded, size: 64, color: kGreen),
                ),
                const SizedBox(height: 20),
                const LText(
                  'Order placed!',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                LText(
                  'Order ID: $id',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const LText(
                  'The store phone got your order instantly. You will see every update here live.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kMuted),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(id: id)),
                  ),
                  child: const SizedBox(
                    width: double.infinity,
                    child: Center(child: LText('Track my order')),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    customerTab.value = 0;
                    Navigator.pop(context);
                  },
                  child: const SizedBox(
                    width: double.infinity,
                    child: Center(child: LText('Continue shopping')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
