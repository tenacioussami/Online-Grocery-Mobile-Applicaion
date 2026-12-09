// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language.dart';

import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../services/tracking.dart';
import '../../state/admin_data.dart';
import '../../widgets/common.dart';
import '../customer/order_screens.dart';
import 'admin_people.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});
  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String filter = 'new';
  String q = '';
  static const filters = [
    ('new', 'New'),
    ('active', 'Active'),
    ('out', 'On the way'),
    ('done', 'Completed'),
    ('cancelled', 'Cancelled'),
    ('all', 'All'),
  ];

  bool _match(AppOrder o) {
    switch (filter) {
      case 'new':
        return o.status == 'placed' || o.cancelRequested;
      case 'active':
        return !o.isFinished;
      case 'out':
        return o.status == 'out' || o.status == 'ready';
      case 'done':
        return o.isCompleted;
      case 'cancelled':
        return o.status == 'cancelled';
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final ql = q.toLowerCase();
    final list = d.orders
        .where(_match)
        .where(
          (o) =>
              ql.isEmpty ||
              o.id.toLowerCase().contains(ql) ||
              o.customerName.toLowerCase().contains(ql) ||
              o.customerPhone.contains(ql),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: LText('Orders (${d.orders.length})')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: tr(context, 'Order ID, customer name or phone'),
            ),
            onChanged: (v) => setState(() => q = v),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final f in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: LText(f.$2),
                      selected: filter == f.$1,
                      onSelected: (_) => setState(() => filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!d.loaded)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(),
              ),
            ),
          if (d.loaded && list.isEmpty)
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No orders here',
              subtitle: 'New customer orders appear instantly.',
            ),
          for (final o in list)
            OrderCard(
              o: o,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AdminOrderDetail(id: o.id)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Admin / rider view of one order: change status, start live GPS, verify handover code.
class AdminOrderDetail extends StatefulWidget {
  const AdminOrderDetail({super.key, required this.id});
  final String id;
  @override
  State<AdminOrderDetail> createState() => _AdminOrderDetailState();
}

class _AdminOrderDetailState extends State<AdminOrderDetail> {
  final code = TextEditingController();

  String? _nextStatus(AppOrder o) {
    final f = o.flow;
    final i = f.indexOf(o.status);
    if (i < 0 || i >= f.length - 2)
      return null; // the last step needs the customer's code
    return f[i + 1];
  }

  String _nextLabel(String s) =>
      const {
        'confirmed': 'Confirm order',
        'packed': 'Mark as packed',
        'out': 'Send out for delivery (creates delivery code)',
        'ready': 'Mark ready for pickup (creates pickup code)',
      }[s] ??
      statusLabel(s);

  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final tracker = context.watch<RiderTracker>();
    final o = d.order(widget.id);
    if (o == null) {
      return Scaffold(
        appBar: AppBar(),
        body: d.loaded
            ? const EmptyState(icon: Icons.search_off, title: 'Order not found')
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final next = _nextStatus(o);
    final mine = tracker.isTracking(o.id);
    final rider = o.riderPos;
    final home = o.address?.pos;
    return Scaffold(
      appBar: AppBar(title: LText(o.id)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (o.cancelRequested)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Note(
                'Customer asked to cancel: "${o.cancelReason}"',
                icon: Icons.report_outlined,
                color: kRed,
                bg: kRedLight,
              ),
            ),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: LText(
                        statusLabel(o.status),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    StatusChip(o.status),
                  ],
                ),
                LText(
                  '${o.isDelivery ? 'Home delivery' : 'Store pickup'} · ${fDateTime(o.createdAt)}',
                  style: const TextStyle(color: kMuted),
                ),
                const SizedBox(height: 12),
                StatusTimeline(o),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ---------------- actions
          if (next != null && !o.isFinished)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BusyButton(
                icon: Icons.arrow_forward,
                label: _nextLabel(next),
                onPressed: () async {
                  await Repo.setStatus(o, next);
                  if (context.mounted)
                    toast(context, 'Status updated. Customer phone notified.');
                },
              ),
            ),
          if (o.status == 'out') ...[
            const SectionHeader('Rider - live tracking'),
            Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    mine
                        ? (tracker.mode == 'gps'
                            ? 'Sharing this phone\'s GPS live with the customer'
                            : 'Simulated drive running (demo)')
                        : 'Start sharing location so the customer can watch the rider on the map.',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (mine && tracker.lastAt != null)
                    LText(
                      'Last sent ${ago(tracker.lastAt!)}',
                      style: const TextStyle(color: kMuted, fontSize: 12.5),
                    ),
                  if (mine && tracker.error != null)
                    LText(tracker.error!, style: const TextStyle(color: kRed)),
                  const SizedBox(height: 10),
                  if (!mine) ...[
                    BusyButton(
                      icon: Icons.gps_fixed,
                      label: 'Start live GPS (this phone)',
                      onPressed: () => RiderTracker.I.startGps(o),
                    ),
                    const SizedBox(height: 8),
                    BusyButton(
                      outlined: true,
                      icon: Icons.route,
                      label: 'Simulate drive (indoor demo)',
                      onPressed: () => RiderTracker.I.startSimulation(o),
                    ),
                  ] else
                    BusyButton(
                      outlined: true,
                      color: kRed,
                      icon: Icons.stop_circle_outlined,
                      label: 'Stop sharing location',
                      onPressed: () => RiderTracker.I.stop(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            LiveMap(store: o.branchPos, home: home, rider: rider, height: 220),
            if (rider != null && home != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: LText(
                  'Distance to customer: ${km(rider, home).toStringAsFixed(2)} km',
                  style: const TextStyle(color: kMuted),
                ),
              ),
          ],
          if (o.status == 'out' || o.status == 'ready') ...[
            SectionHeader(
              o.isDelivery ? 'Hand over & finish' : 'Customer pickup',
            ),
            Box(
              color: const Color(0xFFFFFBE6),
              border: kYellow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    o.isDelivery
                        ? 'Ask the customer for the 6-digit delivery code shown on their phone.'
                        : 'Ask the customer for the 6-digit pickup code shown on their phone.',
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      letterSpacing: 8,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: tr(context, '------'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  BusyButton(
                    icon: Icons.verified,
                    label: o.isDelivery
                        ? 'Verify code & mark delivered'
                        : 'Verify code & mark collected',
                    onPressed: () async {
                      await Repo.confirmHandover(o, code.text);
                      if (RiderTracker.I.isTracking(o.id))
                        await RiderTracker.I.stop();
                      code.clear();
                      if (context.mounted)
                        toast(
                          context,
                          'Done! ${o.total ~/ AppConfig.takaPerPoint} points given to the customer.',
                        );
                    },
                  ),
                ],
              ),
            ),
          ],
          if (!o.isFinished) ...[
            const SizedBox(height: 10),
            BusyButton(
              outlined: true,
              color: kRed,
              icon: Icons.cancel_outlined,
              label:
                  o.cancelRequested ? 'Approve cancellation' : 'Cancel order',
              onPressed: () async {
                final r = o.cancelRequested
                    ? o.cancelReason
                    : await askText(
                        context,
                        'Reason for cancelling',
                        hint: 'e.g. item unavailable',
                      );
                if (r == null) return;
                if (!context.mounted) return;
                if (!await confirmDialog(
                  context,
                  'Cancel ${o.id}?',
                  'Stock will be restored${o.pointsUsed > 0 ? ' and ${o.pointsUsed} points returned' : ''}.',
                  ok: 'Cancel order',
                  danger: true,
                )) return;
                await Repo.setStatus(o, 'cancelled', note: r);
                if (RiderTracker.I.isTracking(o.id))
                  await RiderTracker.I.stop();
              },
            ),
            if (o.cancelRequested) ...[
              const SizedBox(height: 8),
              BusyButton(
                outlined: true,
                label: 'Reject cancellation request',
                onPressed: () async {
                  await Repo.orders.doc(o.id).update({
                    'cancelRequested': false,
                  });
                  await Repo.notify(
                    o.uid,
                    'Cancellation not possible',
                    'Order ${o.id} is already being prepared, so it cannot be cancelled now.',
                    type: 'order',
                    ref: o.id,
                  );
                },
              ),
            ],
          ],
          // ---------------- info
          const SectionHeader('Customer'),
          Box(
            child: Column(
              children: [
                InfoRow('Name', o.customerName),
                InfoRow(
                  'Phone',
                  o.customerPhone.isEmpty ? '-' : o.customerPhone,
                ),
                if (o.isDelivery && o.address != null) ...[
                  InfoRow(
                    'Receiver',
                    '${o.address!.name} · ${o.address!.phone}',
                  ),
                  InfoRow('Address', o.address!.oneLine),
                  InfoRow(
                    'Location',
                    o.address!.lat != null
                        ? 'GPS pin'
                        : 'Area centre (${o.address!.area})',
                  ),
                ],
                InfoRow(
                  o.isDelivery ? 'Branch' : 'Pickup at',
                  'Bazar-Sodai ${o.branch}',
                ),
                InfoRow(o.isDelivery ? 'Slot' : 'Pickup time', o.slot),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CustomerDetailScreen(uid: o.uid),
                      ),
                    ),
                    child: const LText('Customer history & behaviour'),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('Items'),
          Box(
            child: Column(
              children: [
                for (final i in o.items)
                  InfoRow(
                    '${i.qty} x ${i.name} (${i.pid})',
                    money(i.lineTotal),
                  ),
                const Divider(height: 18),
                BillBox(
                  sub: o.sub,
                  discount: o.discount,
                  fee: o.fee,
                  points: o.pointsUsed,
                  total: o.total,
                  delivery: o.isDelivery,
                ),
              ],
            ),
          ),
          const SectionHeader('Payment'),
          Box(
            child: Column(
              children: [
                InfoRow('Method', payLabel(o.payMethod)),
                InfoRow('Status', payStatusLabel(o.payStatus)),
                if (o.payRef.isNotEmpty) InfoRow('Reference', o.payRef),
                if (o.refundStatus.isNotEmpty)
                  InfoRow('Refund', refundLabel(o.refundStatus), color: kBlue),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
