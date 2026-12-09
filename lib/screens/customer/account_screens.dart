// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/language.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/repo.dart';
import '../../services/tracking.dart';
import '../../state/notes.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import '../admin/admin_orders.dart';
import '../admin/admin_shell.dart' show adminTab;
import 'assistant_screen.dart';
import 'order_screens.dart';
import 'product_screens.dart';
import 'shell.dart' show customerTab, OfferProductsScreen;

Future<void> logout(BuildContext context) async {
  if (!await confirmDialog(
    context,
    'Log out?',
    'You will need your password to log in again.',
    ok: 'Log out',
  )) return;
  if (!context.mounted) return;
  final s = context.read<Session>();
  Navigator.of(context).popUntil((r) => r.isFirst);
  customerTab.value = 0;
  adminTab.value = 0;
  await s.signOut();
}

/// Opens whatever a notification points to (order / refund).
void openNote(BuildContext context, AppNote n, {required bool admin}) {
  if (n.ref.isEmpty) return;
  if (n.type == 'offer') {
    if (!admin)
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OfferProductsScreen(offerId: n.ref)),
      );
    return;
  }
  if (n.type == 'order' || n.type == 'refund') {
    if (admin) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AdminOrderDetail(id: n.ref)),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(id: n.ref)),
      );
    }
  }
}

class AccountTab extends StatelessWidget {
  const AccountTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final u = s.user;
    if (u == null) return const SizedBox();
    Widget tile(IconData i, String t, VoidCallback onTap, {String? sub}) =>
        ListTile(
          leading: Icon(i, color: kGreen),
          title: LText(t),
          subtitle: sub == null ? null : LText(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(
        title: const LText('Account'),
        actions: const [LanguageSwitch()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Box(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: kGreen,
                  child: LText(
                    u.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LText(
                        u.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      LText(u.email, style: const TextStyle(color: kMuted)),
                      LText(
                        u.phone.isEmpty ? '-' : u.phone,
                        style: const TextStyle(color: kMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Box(
            color: kAmberLight,
            border: const Color(0xFFF3DDB3),
            child: Row(
              children: [
                const Icon(Icons.stars, color: kAmber, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LText(
                        '${u.points} points',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: kAmber,
                        ),
                      ),
                      LText(
                        'Worth ${money(u.points)} · earn 1 point per ৳${AppConfig.takaPerPoint}',
                        style: const TextStyle(color: kAmber),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder(
            stream: Repo.orders.where('uid', isEqualTo: u.uid).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const SizedBox();
              final ins = insightsOf(
                snap.data!.docs
                    .map((d) => AppOrder.fromMap(d.id, d.data()))
                    .toList(),
              );
              return Box(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LText(
                      'My shopping insights',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InfoRow('Orders', '${ins.orders}'),
                    InfoRow('Total spent', money(ins.spent)),
                    InfoRow('Average basket', money(ins.avgBasket)),
                    InfoRow('Favourite category', ins.favCat),
                    if (ins.topItems.isNotEmpty)
                      InfoRow(
                        'Most bought',
                        '${ins.topItems.first.key} (${ins.topItems.first.value})',
                      ),
                    if (ins.last != null)
                      InfoRow('Last order', fDate(ins.last!)),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Box(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                tile(Icons.favorite_border, 'Saved products',
                    () => push(const SavedProductsScreen())),
                tile(
                  Icons.receipt_long_outlined,
                  'My orders & purchase history',
                  () => push(const OrdersScreen()),
                ),
                tile(
                  Icons.assignment_return_outlined,
                  'Refunds',
                  () => push(const RefundsScreen()),
                ),
                tile(
                  Icons.location_on_outlined,
                  'Saved addresses',
                  () => push(const AddressesScreen()),
                  sub: '${u.addresses.length} saved',
                ),
                tile(
                  Icons.notifications_outlined,
                  'Notifications',
                  () => push(const NotificationsScreen()),
                ),
                tile(
                  Icons.auto_awesome,
                  'AI shopping assistant',
                  () => openAssistant(context),
                ),
                tile(
                  Icons.qr_code_2,
                  'Product barcodes (scanner test)',
                  () => push(const BarcodeSheetScreen()),
                ),
                tile(
                  Icons.lock_reset,
                  'Change password',
                  () => push(const ChangePasswordScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout, color: kRed),
            label: const LText('Log out', style: TextStyle(color: kRed)),
          ),
          const SizedBox(height: 20),
          const Center(
            child: LText(
              'Bazar-Sodai Smart Shopping · v5.0',
              style: TextStyle(color: kMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final list = s.user?.addresses ?? [];
    return Scaffold(
      appBar: AppBar(title: const LText('Saved addresses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddressFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const LText('Add address'),
      ),
      body: list.isEmpty
          ? const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'No saved address',
              subtitle:
                  'Add one for faster checkout and live delivery tracking.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (var i = 0; i < list.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Box(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddressFormScreen(index: i),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on, color: kGreen),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LText(
                                  '${list[i].label} · ${list[i].name}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                LText(list[i].oneLine),
                                LText(
                                  '${list[i].phone}${list[i].lat != null ? ' · GPS saved' : ''}',
                                  style: const TextStyle(
                                    color: kMuted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: kRed),
                            onPressed: () async {
                              if (!await confirmDialog(
                                context,
                                'Delete address?',
                                list[i].oneLine,
                                ok: 'Delete',
                                danger: true,
                              )) return;
                              final next = [...list]..removeAt(i);
                              await Repo.users.doc(s.uid).update({
                                'addresses':
                                    next.map((a) => a.toMap()).toList(),
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class AddressFormScreen extends StatefulWidget {
  const AddressFormScreen({super.key, this.index});
  final int? index;
  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final form = GlobalKey<FormState>();
  String label = 'Home';
  String? area;
  final name = TextEditingController(),
      phone = TextEditingController(),
      line = TextEditingController();
  double? lat, lng;

  @override
  void initState() {
    super.initState();
    final u = context.read<Session>().user!;
    if (widget.index != null && widget.index! < u.addresses.length) {
      final a = u.addresses[widget.index!];
      label = a.label;
      area = a.area;
      name.text = a.name;
      phone.text = a.phone;
      line.text = a.line;
      lat = a.lat;
      lng = a.lng;
    } else {
      name.text = u.name;
      phone.text = u.phone;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: LText(widget.index == null ? 'Add address' : 'Edit address'),
        ),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final l in ['Home', 'Office', 'Other'])
                    ChoiceChip(
                      label: LText(l),
                      selected: label == l,
                      onSelected: (_) => setState(() => label = l),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: name,
                decoration: InputDecoration(
                  labelText: tr(context, 'Receiver name'),
                ),
                validator: validateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: tr(context, 'Receiver mobile'),
                ),
                validator: validatePhone,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: line,
                decoration: InputDecoration(
                  labelText: tr(context, 'House, road, flat'),
                ),
                validator: (v) => (v ?? '').trim().length < 5
                    ? 'Enter full house / road details'
                    : null,
              ),
              const SizedBox(height: 12),
              PickerField(
                label: 'Area (Dhaka)',
                value: area,
                options: areas.keys.toList(),
                icon: Icons.map_outlined,
                onChanged: (v) => setState(() => area = v),
              ),
              const SizedBox(height: 12),
              BusyButton(
                outlined: true,
                icon: Icons.my_location,
                label: lat == null
                    ? 'Use my current GPS location (best for tracking)'
                    : 'GPS saved: ${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}',
                onPressed: () async {
                  final p = await currentLocation();
                  setState(() {
                    lat = p.latitude;
                    lng = p.longitude;
                    if (area == null) {
                      final near = areas.entries.toList()
                        ..sort(
                            (a, b) => km(p, a.value).compareTo(km(p, b.value)));
                      area = near.first.key;
                    }
                  });
                },
              ),
              const SizedBox(height: 20),
              BusyButton(
                label: 'Save address',
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  if (area == null) throw AppException('Select your area.');
                  final s = context.read<Session>();
                  final a = Address(
                    label: label,
                    name: name.text.trim(),
                    phone: cleanPhone(phone.text),
                    line: line.text.trim(),
                    area: area!,
                    lat: lat,
                    lng: lng,
                  );
                  final list = [...s.user!.addresses];
                  if (widget.index != null && widget.index! < list.length) {
                    list[widget.index!] = a;
                  } else {
                    list.add(a);
                  }
                  await Repo.users.doc(s.uid).update({
                    'addresses': list.map((e) => e.toMap()).toList(),
                  });
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final DateTime seenBefore;
  @override
  void initState() {
    super.initState();
    final n = context.read<NoteCenter>();
    seenBefore = n.lastSeen;
    WidgetsBinding.instance.addPostFrameCallback((_) => n.markSeen());
  }

  IconData _icon(String t) => switch (t) {
        'order' => Icons.receipt_long,
        'refund' => Icons.assignment_return,
        'offer' => Icons.local_fire_department,
        'promo' => Icons.campaign,
        'price' => Icons.trending_down,
        'user' => Icons.person_add,
        _ => Icons.notifications,
      };

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NoteCenter>().notes;
    final admin = context.watch<Session>().isAdmin;
    return Scaffold(
      appBar: AppBar(title: const LText('Notifications')),
      body: notes.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none,
              title: 'No notifications yet',
              subtitle:
                  'Order updates, Dhamaka offers and promotions appear here instantly.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notes.length,
              separatorBuilder: (c, i) => const SizedBox(height: 8),
              itemBuilder: (c, i) {
                final n = notes[i];
                final isNew = n.createdAt.isAfter(seenBefore);
                return Box(
                  color: isNew ? const Color(0xFFF3FAF5) : Colors.white,
                  onTap: () => openNote(context, n, admin: admin),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: kGreenLight,
                        child: Icon(_icon(n.type), color: kGreen, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LText(
                              language(context).isBangla && n.titleBn.isNotEmpty
                                  ? n.titleBn
                                  : n.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            LText(
                              language(context).isBangla && n.bodyBn.isNotEmpty
                                  ? n.bodyBn
                                  : n.body,
                            ),
                            const SizedBox(height: 4),
                            LText(
                              ago(n.createdAt),
                              style: const TextStyle(
                                color: kMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isNew) const Pill('NEW'),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final form = GlobalKey<FormState>();
  final cur = TextEditingController(),
      next = TextEditingController(),
      next2 = TextEditingController();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const LText('Change password')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: cur,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'Current password'),
                ),
                validator: requiredField,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: next,
                obscureText: true,
                decoration:
                    InputDecoration(labelText: tr(context, 'New password')),
                validator: validatePassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: next2,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'Confirm new password'),
                ),
                validator: (v) =>
                    v == next.text ? null : 'Passwords do not match',
              ),
              const SizedBox(height: 20),
              BusyButton(
                label: 'Update password',
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  await AuthService.changePassword(cur.text, next.text);
                  if (!context.mounted) return;
                  toast(context, 'Password updated');
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}
