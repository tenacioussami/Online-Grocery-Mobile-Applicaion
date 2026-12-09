// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language.dart';

import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../state/admin_data.dart';
import '../../widgets/common.dart';
import '../customer/order_screens.dart';
import 'admin_orders.dart';

class AdminRefundsScreen extends StatefulWidget {
  const AdminRefundsScreen({super.key});
  @override
  State<AdminRefundsScreen> createState() => _AdminRefundsScreenState();
}

class _AdminRefundsScreenState extends State<AdminRefundsScreen> {
  String filter = 'open';
  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final list = d.refunds
        .where(
          (r) => filter == 'all' || (filter == 'open' ? r.isOpen : !r.isOpen),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const LText('Refund requests')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'open',
                label: LText(
                  'Open (${d.refunds.where((r) => r.isOpen).length})',
                ),
              ),
              const ButtonSegment(value: 'closed', label: LText('Closed')),
              const ButtonSegment(value: 'all', label: LText('All')),
            ],
            selected: {filter},
            onSelectionChanged: (v) => setState(() => filter = v.first),
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            const EmptyState(
              icon: Icons.assignment_turned_in_outlined,
              title: 'Nothing here',
              subtitle: 'Customer refund requests appear instantly.',
            ),
          for (final r in list)
            RefundCard(
              r: r,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AdminRefundDetail(id: r.id)),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminRefundDetail extends StatefulWidget {
  const AdminRefundDetail({super.key, required this.id});
  final String id;
  @override
  State<AdminRefundDetail> createState() => _AdminRefundDetailState();
}

class _AdminRefundDetailState extends State<AdminRefundDetail> {
  final remarks = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final matches = d.refunds.where((r) => r.id == widget.id).toList();
    if (matches.isEmpty)
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Refund not found',
        ),
      );
    final r = matches.first;
    final o = d.order(r.orderId);
    Future<void> act(
      String s, {
      bool needRemark = false,
      String? confirm,
    }) async {
      if (needRemark && remarks.text.trim().length < 5)
        throw AppException(
          'Write a reason for the customer (min 5 characters).',
        );
      if (confirm != null &&
          !await confirmDialog(context, 'Are you sure?', confirm, ok: 'Yes'))
        return;
      await Repo.setRefundStatus(r, s, remarks: remarks.text.trim());
      remarks.clear();
      if (context.mounted)
        toast(
          context,
          'Refund ${refundLabel(s).toLowerCase()} - customer notified.',
        );
    }

    return Scaffold(
      appBar: AppBar(title: const LText('Refund request')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RefundCard(r: r),
          if (o != null) ...[
            const SectionHeader('Order'),
            OrderCard(
              o: o,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AdminOrderDetail(id: o.id)),
              ),
            ),
          ],
          const SectionHeader('Decision'),
          TextField(
            controller: remarks,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: tr(context, 'Note to customer (required to reject)'),
            ),
          ),
          const SizedBox(height: 12),
          if (r.status == 'requested') ...[
            BusyButton(
              icon: Icons.check,
              label: 'Approve refund',
              onPressed: () => act('approved'),
            ),
            const SizedBox(height: 8),
            BusyButton(
              outlined: true,
              color: kRed,
              icon: Icons.close,
              label: 'Reject',
              onPressed: () => act('rejected', needRemark: true),
            ),
          ],
          if (r.status == 'approved')
            BusyButton(
              icon: Icons.sync,
              label: 'Mark processing (sending money)',
              onPressed: () => act('processing'),
            ),
          if (r.status == 'approved' || r.status == 'processing') ...[
            const SizedBox(height: 8),
            BusyButton(
              icon: Icons.verified,
              label: 'Mark refund completed',
              onPressed: () => act(
                'completed',
                confirm:
                    'Only mark completed AFTER ${money(r.amount)} was actually sent to ${r.destMethod} ${r.destAccount}.',
              ),
            ),
          ],
          if (!r.isOpen)
            Note(
              'This refund is ${refundLabel(r.status).toLowerCase()}.',
              icon: Icons.lock_outline,
            ),
        ],
      ),
    );
  }
}

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final ql = q.toLowerCase();
    final list = d.customers
        .where(
          (u) =>
              ql.isEmpty ||
              u.name.toLowerCase().contains(ql) ||
              u.phone.contains(ql) ||
              u.email.contains(ql),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: LText('Customers (${d.customers.length})')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: tr(context, 'Name, phone or email'),
            ),
            onChanged: (v) => setState(() => q = v),
          ),
          const SizedBox(height: 12),
          for (final u in list)
            Builder(
              builder: (context) {
                final ins = insightsOf(d.ordersOf(u.uid));
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Box(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CustomerDetailScreen(uid: u.uid),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: kGreenLight,
                          child: LText(
                            u.initials,
                            style: const TextStyle(
                              color: kGreenDark,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LText(
                                u.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              LText(
                                '${u.phone} · ${ins.orders} orders · ${money(ins.spent)}',
                                style: const TextStyle(
                                  color: kMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                              LText(
                                ins.segment,
                                style: const TextStyle(
                                  color: kBlue,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!u.verified)
                          const Pill(
                            'Unverified',
                            color: kAmber,
                            bg: kAmberLight,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Purchase behaviour + purchase history for one customer.
class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({super.key, required this.uid});
  final String uid;
  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final matches = d.customers.where((u) => u.uid == uid).toList();
    final orders = d.ordersOf(uid);
    final ins = insightsOf(orders);
    final u = matches.isEmpty ? null : matches.first;
    return Scaffold(
      appBar: AppBar(title: LText(u?.name ?? 'Customer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (u != null)
            Box(
              child: Column(
                children: [
                  InfoRow('Email', u.email),
                  InfoRow('Phone', u.phone),
                  InfoRow('Verified', u.verified ? 'Yes (OTP)' : 'No'),
                  InfoRow('Points', '${u.points}'),
                  InfoRow('Joined', fDate(u.createdAt)),
                ],
              ),
            ),
          const SectionHeader('Purchase behaviour'),
          Box(
            child: Column(
              children: [
                InfoRow('Segment', ins.segment, bold: true),
                InfoRow('Orders', '${ins.orders}'),
                InfoRow('Total spent', money(ins.spent)),
                InfoRow('Average basket', money(ins.avgBasket)),
                InfoRow('Favourite category', ins.favCat),
                if (ins.last != null)
                  InfoRow(
                    'Last order',
                    '${fDate(ins.last!)} (${ago(ins.last!)})',
                  ),
              ],
            ),
          ),
          if (ins.topItems.isNotEmpty) ...[
            const SectionHeader('Most bought products'),
            Box(
              child: Column(
                children: [
                  for (final e in ins.topItems)
                    InfoRow(e.key, '${e.value} pcs'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (u != null)
            BusyButton(
              outlined: true,
              icon: Icons.message_outlined,
              label: 'Send personal discount message',
              onPressed: () async {
                final msg = await askText(
                  context,
                  'Message to ${u.name}',
                  hint:
                      'e.g. 10% off on your favourite ${ins.favCat} this week!',
                );
                if (msg == null) return;
                await Repo.notify(
                  u.uid,
                  'A message from Bazar-Sodai',
                  msg,
                  type: 'promo',
                );
                if (context.mounted) toast(context, 'Sent to ${u.name}');
              },
            ),
          SectionHeader('Purchase history (${orders.length})'),
          if (orders.isEmpty)
            const LText('No orders yet.', style: TextStyle(color: kMuted)),
          for (final o in orders)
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
