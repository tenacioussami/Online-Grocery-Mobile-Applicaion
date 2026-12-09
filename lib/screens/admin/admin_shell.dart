// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/language.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../state/admin_data.dart';
import '../../state/catalog.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import '../customer/account_screens.dart';
import '../customer/order_screens.dart';
import '../customer/product_screens.dart';
import '../customer/scanner_screen.dart';
import '../customer/shell.dart' show NotificationBell;
import 'admin_marketing.dart';
import 'admin_orders.dart';
import 'admin_people.dart';
import 'admin_products.dart';

final adminTab = ValueNotifier<int>(0);

Future<void> adminScan(BuildContext context) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerScreen(
          onFound: (c, p) => Navigator.push(
            c,
            MaterialPageRoute(builder: (_) => ProductFormScreen(product: p)),
          ),
        ),
      ),
    );

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});
  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final activeOfferCount = context.watch<Catalog>().liveOffers.length;
    return ValueListenableBuilder<int>(
      valueListenable: adminTab,
      builder: (context, i, _) => Scaffold(
        body: IndexedStack(
          index: i,
          children: const [
            AdminDashboard(),
            AdminOrdersScreen(),
            AdminProductsScreen(),
            OffersScreen(),
            AdminMoreScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => adminTab.value = v,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: tr(context, 'Dashboard'),
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: d.newOrders > 0,
                label: LText('${d.newOrders}'),
                child: const Icon(Icons.receipt_long_outlined),
              ),
              label: tr(context, 'Orders'),
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: tr(context, 'Products'),
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: activeOfferCount > 0,
                label: LText('$activeOfferCount'),
                child: const Icon(Icons.assignment_return_outlined),
              ),
              label: tr(context, 'Offers'),
            ),
            NavigationDestination(
              icon: Icon(Icons.menu),
              label: tr(context, 'More'),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});
  @override
  Widget build(BuildContext context) {
    final d = context.watch<AdminData>();
    final cat = context.watch<Catalog>();
    final now = DateTime.now();
    final today = d.orders
        .where(
          (o) =>
              o.createdAt.year == now.year &&
              o.createdAt.month == now.month &&
              o.createdAt.day == now.day &&
              o.status != 'cancelled',
        )
        .toList();
    final active = d.orders.where((o) => !o.isFinished).toList();
    final revenue = d.orders
        .where((o) => o.isCompleted)
        .fold<int>(0, (a, o) => a + o.total);
    final top = cat.products.where((p) => p.sold > 0).toList()
      ..sort((a, b) => b.sold.compareTo(a.sold));
    Widget stat(
      String label,
      String value,
      IconData icon,
      Color c, {
      VoidCallback? onTap,
    }) =>
        Box(
          onTap: onTap,
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: c.withValues(alpha: .12),
                child: Icon(icon, color: c),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      value,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    LText(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(
        title: const LText('Admin dashboard'),
        actions: const [LanguageSwitch(), NotificationBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (cat.loaded && cat.products.isEmpty)
            Box(
              color: kAmberLight,
              border: const Color(0xFFF3DDB3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LText(
                    'Step 1: load the product catalogue',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  const LText(
                    'Adds 40 sample products, each with a Product ID and a unique EAN-13 barcode. You can edit prices and stock later.',
                  ),
                  const SizedBox(height: 10),
                  BusyButton(
                    icon: Icons.download,
                    label: 'Load demo catalogue',
                    onPressed: () async {
                      final n = await Repo.seedCatalog();
                      if (context.mounted) toast(context, '$n products added');
                    },
                  ),
                ],
              ),
            ),
          if (cat.error != null)
            Note(
              cat.error!,
              color: kRed,
              bg: kRedLight,
              icon: Icons.error_outline,
            ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
            padding: const EdgeInsets.only(top: 12),
            children: [
              stat(
                'New orders',
                '${d.newOrders}',
                Icons.fiber_new,
                kBlue,
                onTap: () => adminTab.value = 1,
              ),
              stat(
                'Active orders',
                '${active.length}',
                Icons.local_shipping_outlined,
                kAmber,
                onTap: () => adminTab.value = 1,
              ),
              stat("Today's orders", '${today.length}', Icons.today, kGreen),
              stat(
                'Revenue (completed)',
                money(revenue),
                Icons.payments_outlined,
                kGreenDark,
              ),
              stat(
                'Refund requests',
                '${d.openRefunds}',
                Icons.assignment_return_outlined,
                kRed,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AdminRefundsScreen())),
              ),
              stat(
                'Customers',
                '${d.customers.length}',
                Icons.people_outline,
                kBlue,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CustomersScreen()),
                ),
              ),
            ],
          ),
          const SectionHeader('Quick actions'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.local_fire_department, color: kRed),
                label: const LText('Dhamaka offer'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OffersScreen()),
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.campaign, color: kBlue),
                label: const LText('Send promotion'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PromoScreen()),
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.qr_code_scanner, color: kGreen),
                label: const LText('Scan product'),
                onPressed: () => adminScan(context),
              ),
              ActionChip(
                avatar: const Icon(Icons.qr_code_2, color: kGreen),
                label: const LText('Barcode labels'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BarcodeSheetScreen()),
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.add_box_outlined, color: kGreen),
                label: const LText('Add product'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProductFormScreen()),
                ),
              ),
            ],
          ),
          SectionHeader(
            'Live orders (${active.length})',
            action: 'All orders',
            onTap: () => adminTab.value = 1,
          ),
          if (active.isEmpty)
            const Note(
              'No active orders. Place one from the customer phone - it appears here instantly.',
            ),
          for (final o in active.take(6))
            OrderCard(
              o: o,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AdminOrderDetail(id: o.id)),
              ),
            ),
          if (cat.lowStock.isNotEmpty) ...[
            SectionHeader('Low stock (${cat.lowStock.length})'),
            Box(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final p in cat.lowStock.take(8))
                    ListTile(
                      leading: ProductThumb(p, size: 40),
                      title: LText(
                        p.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: LText('${p.id} · ${p.unit}'),
                      trailing: StockText(p),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductFormScreen(product: p),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (top.isNotEmpty) ...[
            const SectionHeader('Top sellers'),
            Box(
              child: Column(
                children: [
                  for (final p in top.take(5))
                    InfoRow(p.fullName, '${p.sold} sold'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class AdminMoreScreen extends StatelessWidget {
  const AdminMoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final cat = context.watch<Catalog>();
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    Widget tile(IconData i, String t, String sub, VoidCallback onTap) =>
        ListTile(
          leading: Icon(i, color: kGreen),
          title: LText(t),
          subtitle: LText(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );
    return Scaffold(
      appBar: AppBar(
        title: const LText('More'),
        actions: const [LanguageSwitch()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Box(
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: kGreen,
                  child: Icon(Icons.admin_panel_settings, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LText(
                        s.user?.name ?? 'Admin',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      LText(
                        '${s.fbUser?.email ?? ''} · Admin + Rider',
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
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                tile(Icons.assignment_return_outlined, 'Refunds',
                    'Refund requests', () => push(const AdminRefundsScreen())),
                tile(
                  Icons.local_fire_department,
                  'Offer studio',
                  'Time-limited discounts with countdown',
                  () => push(const OffersScreen()),
                ),
                tile(
                  Icons.campaign,
                  'Promotional notification',
                  'Send a message to every customer',
                  () => push(const PromoScreen()),
                ),
                tile(
                  Icons.people_outline,
                  'Customers & purchase behaviour',
                  'History, segments, top products',
                  () => push(const CustomersScreen()),
                ),
                tile(
                  Icons.qr_code_2,
                  'Barcode labels',
                  'Every product barcode (scan / print)',
                  () => push(const BarcodeSheetScreen()),
                ),
                tile(
                  Icons.qr_code_scanner,
                  'Scan product',
                  'Scan a barcode to edit price / stock',
                  () => adminScan(context),
                ),
                tile(
                  Icons.notifications_outlined,
                  'Notifications',
                  'New orders, refunds, registrations',
                  () => push(const NotificationsScreen()),
                ),
              ],
            ),
          ),
          const SectionHeader('Catalogue tools'),
          BusyButton(
            outlined: true,
            icon: Icons.auto_fix_high,
            label: 'Generate missing / duplicate barcodes',
            onPressed: () async {
              final n = await Repo.fixBarcodes(cat.products);
              if (context.mounted)
                toast(
                  context,
                  n == 0
                      ? 'All ${cat.products.length} products already have valid unique barcodes.'
                      : 'Generated $n new barcodes.',
                );
            },
          ),
          const SizedBox(height: 10),
          BusyButton(
            outlined: true,
            icon: Icons.restart_alt,
            label: 'Reload demo catalogue (resets prices & stock)',
            onPressed: () async {
              if (!await confirmDialog(
                context,
                'Reload catalogue?',
                'All 40 demo products will be reset to their original price and stock.',
                ok: 'Reload',
                danger: true,
              )) return;
              final n = await Repo.seedCatalog();
              if (context.mounted) toast(context, '$n products reloaded');
            },
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout, color: kRed),
            label: const LText('Log out', style: TextStyle(color: kRed)),
          ),
        ],
      ),
    );
  }
}

/// Small helper shared by admin screens.
String customerLabel(AppOrder o) =>
    '${o.customerName} · ${o.customerPhone.isEmpty ? '-' : o.customerPhone}';
