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
import 'assistant_screen.dart';
import 'shell.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.watch<Session>().uid;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const LText('My orders'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'Past'),
            ],
          ),
        ),
        body: StreamBuilder(
          stream: Repo.orders.where('uid', isEqualTo: uid).snapshots(),
          builder: (context, snap) {
            if (snap.hasError)
              return EmptyState(
                icon: Icons.error_outline,
                title: 'Could not load orders',
                subtitle: errText(snap.error!),
              );
            if (!snap.hasData)
              return const Center(child: CircularProgressIndicator());
            final all = snap.data!.docs
                .map((d) => AppOrder.fromMap(d.id, d.data()))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            Widget list(List<AppOrder> l, String empty) => l.isEmpty
                ? EmptyState(icon: Icons.receipt_long_outlined, title: empty)
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [for (final o in l) OrderCard(o: o)],
                  );
            return TabBarView(
              children: [
                list(
                  all.where((o) => !o.isFinished).toList(),
                  'No active orders',
                ),
                list(
                  all.where((o) => o.isFinished).toList(),
                  'No past orders yet',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.o, this.onTap});
  final AppOrder o;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Box(
          onTap: onTap ??
              () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(id: o.id)),
                  ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: LText(
                      o.id,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  StatusChip(o.status),
                ],
              ),
              const SizedBox(height: 4),
              LText(
                '${fDateTime(o.createdAt)} · ${o.itemCount} items · ${o.isDelivery ? 'Delivery' : 'Pickup'}',
                style: const TextStyle(color: kMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: LText(
                      o.items.map((i) => i.name).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  LText(
                    money(o.total),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              if (o.cancelRequested || o.refundStatus.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    if (o.cancelRequested)
                      const Pill('Cancel requested',
                          color: kRed, bg: kRedLight),
                    if (o.refundStatus.isNotEmpty)
                      Pill(
                        'Refund: ${refundLabel(o.refundStatus)}',
                        color: kBlue,
                        bg: kBlueLight,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
}

/// Live order page for the CUSTOMER. Updates instantly when the admin phone changes the status.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: Repo.orders.doc(id).snapshots(),
        builder: (context, snap) {
          if (snap.hasError)
            return Scaffold(
              appBar: AppBar(),
              body: EmptyState(
                icon: Icons.error_outline,
                title: 'Could not load order',
                subtitle: errText(snap.error!),
              ),
            );
          if (!snap.hasData)
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: CircularProgressIndicator()),
            );
          if (!snap.data!.exists)
            return Scaffold(
              appBar: AppBar(),
              body: const EmptyState(
                icon: Icons.search_off,
                title: 'Order not found',
              ),
            );
          final o = AppOrder.fromMap(snap.data!.id, snap.data!.data()!);
          return Scaffold(
            appBar: AppBar(
              title: LText(o.id),
              actions: [
                IconButton(
                  tooltip: 'Ask AI',
                  icon: const Icon(Icons.auto_awesome),
                  onPressed: () => openAssistant(context),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                        'Placed ${fDateTime(o.createdAt)}',
                        style: const TextStyle(color: kMuted),
                      ),
                      const SizedBox(height: 14),
                      StatusTimeline(o),
                    ],
                  ),
                ),
                if (o.cancelRequested) ...[
                  const SizedBox(height: 10),
                  const Note(
                    'Cancellation requested. The store will confirm soon.',
                    icon: Icons.hourglass_top,
                    color: kAmber,
                    bg: kAmberLight,
                  ),
                ],
                if ((o.status == 'out' || o.status == 'ready') &&
                    o.handoverOtpId.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  HandoverCodeCard(o: o),
                ],
                if (o.isDelivery && !o.isFinished) ...[
                  const SectionHeader('Live tracking'),
                  LiveMap(
                    store: o.branchPos,
                    home: o.address?.pos,
                    rider: o.riderPos,
                    height: 200,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TrackingScreen(id: o.id)),
                    ),
                    icon: const Icon(Icons.map_outlined),
                    label: const LText('Open full-screen tracking'),
                  ),
                ],
                const SectionHeader('Items'),
                Box(
                  child: Column(
                    children: [
                      for (final i in o.items)
                        InfoRow(
                          '${i.qty} x ${i.name} (${i.unit})',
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
                const SectionHeader('Details'),
                Box(
                  child: Column(
                    children: [
                      InfoRow('Payment', payLabel(o.payMethod)),
                      InfoRow('Payment status', payStatusLabel(o.payStatus)),
                      if (o.payRef.isNotEmpty)
                        InfoRow('Transaction ref', o.payRef),
                      if (o.isDelivery && o.address != null)
                        InfoRow(
                          'Deliver to',
                          '${o.address!.name}, ${o.address!.oneLine}',
                        ),
                      InfoRow(
                        o.isDelivery ? 'From branch' : 'Pickup branch',
                        'Bazar-Sodai ${o.branch}',
                      ),
                      InfoRow(
                        o.isDelivery ? 'Delivery time' : 'Pickup time',
                        o.slot,
                      ),
                      if (o.pointsEarned > 0)
                        InfoRow(
                          'Points earned',
                          '+${o.pointsEarned}',
                          color: kGreen,
                        ),
                      if (o.refundStatus.isNotEmpty)
                        InfoRow(
                          'Refund',
                          refundLabel(o.refundStatus),
                          color: kBlue,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (o.status == 'placed' && !o.cancelRequested)
                  BusyButton(
                    outlined: true,
                    color: kRed,
                    icon: Icons.cancel_outlined,
                    label: 'Request cancellation',
                    onPressed: () async {
                      final r = await askText(
                        context,
                        'Why cancel?',
                        hint: 'e.g. ordered by mistake',
                      );
                      if (r == null) return;
                      await Repo.requestCancel(o, r);
                      if (context.mounted)
                        toast(context, 'Cancel request sent to the store.');
                    },
                  ),
                if (o.isCompleted ||
                    (o.status == 'cancelled' &&
                        o.payStatus == 'demo_paid')) ...[
                  if (o.refundStatus.isEmpty)
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RefundRequestScreen(order: o),
                        ),
                      ),
                      icon: const Icon(Icons.assignment_return_outlined),
                      label: const LText('Request a refund'),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RefundsScreen()),
                      ),
                      icon: const Icon(Icons.assignment_return_outlined),
                      label:
                          LText('View refund (${refundLabel(o.refundStatus)})'),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final cat = context.read<Catalog>();
                      final cart = context.read<CartState>();
                      var added = 0;
                      for (final i in o.items) {
                        final p = cat.byId(i.pid);
                        if (p != null && p.stock > 0) {
                          final err = await cart.add(
                            p,
                            by: i.qty > p.stock ? p.stock : i.qty,
                          );
                          if (err == null) added++;
                        }
                      }
                      if (!context.mounted) return;
                      toast(
                        context,
                        added == 0
                            ? 'Items are out of stock now.'
                            : '$added items added to cart',
                      );
                      if (added > 0) {
                        customerTab.value = 3;
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      }
                    },
                    icon: const Icon(Icons.replay),
                    label: const LText('Order again'),
                  ),
                ],
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      );
}

/// The customer sees the one-time handover code. The rider must type it to finish the order.
class HandoverCodeCard extends StatelessWidget {
  const HandoverCodeCard({super.key, required this.o});
  final AppOrder o;
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: Repo.otps.doc(o.handoverOtpId).get(),
        builder: (context, snap) {
          final code = snap.data?.data()?['code'];
          return Box(
            color: const Color(0xFFFFFBE6),
            border: kYellow,
            child: Column(
              children: [
                LText(
                  o.isDelivery ? 'Your delivery code' : 'Your pickup code',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                LText(
                  code == null ? '------' : '$code',
                  style: const TextStyle(
                    fontSize: 36,
                    letterSpacing: 10,
                    fontWeight: FontWeight.w900,
                    color: kGreenDark,
                  ),
                ),
                const SizedBox(height: 4),
                LText(
                  o.isDelivery
                      ? 'Tell this code to the rider ONLY after you receive your items.'
                      : 'Show this code at the ${o.branch} counter to collect.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted, fontSize: 13),
                ),
              ],
            ),
          );
        },
      );
}

class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: Repo.orders.doc(id).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData || !snap.data!.exists)
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: CircularProgressIndicator()),
            );
          final o = AppOrder.fromMap(snap.data!.id, snap.data!.data()!);
          final home = o.address?.pos;
          final rider = o.riderPos;
          final remain =
              (rider != null && home != null) ? km(rider, home) : null;
          final eta =
              remain == null ? null : (remain / AppConfig.riderKmh * 60).ceil();
          return Scaffold(
            appBar: AppBar(title: LText('Tracking ${o.id}')),
            body: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: LiveMap(
                      store: o.branchPos,
                      home: home,
                      rider: rider,
                      height: double.infinity,
                    ),
                  ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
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
                        const SizedBox(height: 6),
                        if (o.status == 'delivered')
                          const LText(
                            'Delivered. Thank you!',
                            style: TextStyle(
                              color: kGreen,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        else if (rider == null || remain == null)
                          const LText(
                            'The rider location will appear here as soon as the store starts the trip.',
                            style: TextStyle(color: kMuted),
                          )
                        else ...[
                          LText(
                            remain < 0.08
                                ? 'Rider has arrived!'
                                : 'Rider is ${remain.toStringAsFixed(1)} km away · about $eta min',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          LText(
                            'Last update ${o.riderAt == null ? '-' : ago(o.riderAt!)} · ${o.riderMode == 'gps' ? 'live GPS from rider phone' : 'simulated route (demo)'}',
                            style:
                                const TextStyle(color: kMuted, fontSize: 12.5),
                          ),
                        ],
                        if (o.status == 'out' &&
                            o.handoverOtpId.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          HandoverCodeCard(o: o),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class RefundRequestScreen extends StatefulWidget {
  const RefundRequestScreen({super.key, required this.order});
  final AppOrder order;
  @override
  State<RefundRequestScreen> createState() => _RefundRequestScreenState();
}

class _RefundRequestScreenState extends State<RefundRequestScreen> {
  static const reasons = [
    'Damaged item',
    'Wrong item',
    'Missing item',
    'Expired product',
    'Quality issue',
    'Order cancelled',
    'Other',
  ];
  String reason = reasons.first;
  final details = TextEditingController();
  late final amount = TextEditingController(text: '${widget.order.total}');
  String dest = 'bkash';
  final account = TextEditingController();

  bool get paidOnline =>
      widget.order.payMethod == 'bkash' ||
      widget.order.payMethod == 'nagad' ||
      widget.order.payMethod == 'card';

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Scaffold(
      appBar: AppBar(title: const LText('Request refund')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Box(
            child: Column(
              children: [
                InfoRow('Order', o.id, bold: true),
                InfoRow('Paid', '${money(o.total)} · ${payLabel(o.payMethod)}'),
              ],
            ),
          ),
          const SectionHeader('Reason'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in reasons)
                ChoiceChip(
                  label: LText(r),
                  selected: reason == r,
                  onSelected: (_) => setState(() => reason = r),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: details,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tr(
                context,
                'Tell us what happened (min 10 characters)',
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: tr(context, 'Refund amount (max ${money(o.total)})'),
              prefixText: '৳ ',
            ),
          ),
          const SectionHeader('Refund to'),
          if (paidOnline)
            Note(
              'Money will go back to the same ${payLabel(o.payMethod)} used for payment (${o.payRef}).',
              icon: Icons.account_balance_wallet_outlined,
            )
          else ...[
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'bkash', label: LText('bKash')),
                ButtonSegment(value: 'nagad', label: LText('Nagad')),
              ],
              selected: {dest},
              onSelectionChanged: (v) => setState(() => dest = v.first),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: account,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: tr(context, 'Wallet number to receive refund'),
                prefixIcon: Icon(Icons.phone_android),
              ),
            ),
          ],
          const SizedBox(height: 20),
          BusyButton(
            label: 'Submit refund request',
            onPressed: () async {
              final a = int.tryParse(amount.text.trim()) ?? 0;
              if (a < 1 || a > o.total)
                throw AppException(
                  'Amount must be between ৳1 and ${money(o.total)}.',
                );
              if (details.text.trim().length < 10)
                throw AppException(
                  'Please describe the problem (at least 10 characters).',
                );
              String m, acc;
              if (paidOnline) {
                m = payLabel(o.payMethod);
                acc = o.payRef;
              } else {
                if (validatePhone(account.text) != null)
                  throw AppException('Enter a valid 11-digit wallet number.');
                m = payLabel(dest);
                acc = cleanPhone(account.text);
              }
              await Repo.requestRefund(
                o: o,
                amount: a,
                reason: reason,
                details: details.text.trim(),
                destMethod: m,
                destAccount: acc,
              );
              if (!context.mounted) return;
              toast(context, 'Refund request sent. The store will review it.');
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 10),
          const Note(
            'A refund is marked "completed" only after the store actually sends the money.',
            icon: Icons.verified_user_outlined,
          ),
        ],
      ),
    );
  }
}

class RefundsScreen extends StatelessWidget {
  const RefundsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.watch<Session>().uid;
    return Scaffold(
      appBar: AppBar(title: const LText('My refunds')),
      body: StreamBuilder(
        stream: Repo.refunds.where('uid', isEqualTo: uid).snapshots(),
        builder: (context, snap) {
          if (snap.hasError)
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Could not load',
              subtitle: errText(snap.error!),
            );
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          final list = snap.data!.docs
              .map((d) => Refund.fromMap(d.id, d.data()))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          if (list.isEmpty)
            return const EmptyState(
              icon: Icons.assignment_return_outlined,
              title: 'No refund requests',
              subtitle: 'You can request a refund from a delivered order.',
            );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [for (final r in list) RefundCard(r: r)],
          );
        },
      ),
    );
  }
}

class RefundCard extends StatelessWidget {
  const RefundCard({super.key, required this.r, this.onTap});
  final Refund r;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Box(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: LText(
                      '${money(r.amount)} · ${r.orderId}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  StatusChip(r.status, refund: true),
                ],
              ),
              const SizedBox(height: 4),
              LText(
                '${r.customerName.isEmpty ? '' : '${r.customerName} · '}${r.reason} · ${fDateTime(r.createdAt)}',
                style: const TextStyle(color: kMuted, fontSize: 12.5),
              ),
              if (r.details.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: LText(r.details),
                ),
              const SizedBox(height: 6),
              LText(
                'Refund to: ${r.destMethod} ${r.destAccount}',
                style: const TextStyle(fontSize: 12.5),
              ),
              if (r.remarks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: LText(
                    'Store note: ${r.remarks}',
                    style: const TextStyle(color: kBlue, fontSize: 12.5),
                  ),
                ),
              const SizedBox(height: 8),
              for (final h in r.history)
                LText(
                  '• ${refundLabel(h.s)} - ${fDateTime(h.at)}${h.note.isEmpty ? '' : ' (${h.note})'}',
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
            ],
          ),
        ),
      );
}
