// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/language.dart';
import '../../widgets/offer_banner.dart';
import '../../widgets/media_widgets.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../state/cart.dart';
import '../../state/catalog.dart';
import '../../state/notes.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import 'account_screens.dart';
import 'assistant_screen.dart';
import 'checkout_screens.dart';
import 'scanner_screen.dart';

final customerTab = ValueNotifier<int>(0);
final shopCategory = ValueNotifier<String>('all');

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: customerTab,
      builder: (context, i, _) => Scaffold(
        body: IndexedStack(
          index: i,
          children: const [
            HomeTab(),
            ShopTab(),
            SizedBox(),
            CartScreen(asTab: true),
            AccountTab(),
          ],
        ),
        bottomNavigationBar: CustomerBottomNav(
            selectedIndex: i,
            onSelected: (value) {
              if (value == 2) {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ScannerScreen()));
              } else {
                customerTab.value = value;
              }
            }),
      ),
    );
  }
}

class CustomerBottomNav extends StatelessWidget {
  const CustomerBottomNav(
      {super.key, required this.selectedIndex, required this.onSelected});
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    final count = context.watch<CartState>().count;
    return DecoratedBox(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: kBorder))),
        child: NavigationBar(
            height: 62,
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
            destinations: [
              NavigationDestination(
                  icon: const Icon(Icons.home_outlined, size: 23),
                  selectedIcon: const Icon(Icons.home, color: kGreen, size: 23),
                  label: tr(context, 'Home')),
              NavigationDestination(
                  icon: const Icon(Icons.grid_view_outlined, size: 21),
                  label: tr(context, 'Shop')),
              NavigationDestination(
                  icon: Container(
                      width: 42,
                      height: 34,
                      decoration: BoxDecoration(
                          color: kGreen,
                          borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.qr_code_scanner,
                          color: Colors.white, size: 24)),
                  label: tr(context, 'Scan')),
              NavigationDestination(
                  icon: Badge(
                      isLabelVisible: count > 0,
                      label: LText('$count'),
                      child:
                          const Icon(Icons.shopping_cart_outlined, size: 23)),
                  label: tr(context, 'Cart')),
              NavigationDestination(
                  icon: const Icon(Icons.person_outline, size: 23),
                  label: tr(context, 'Account')),
            ]));
  }
}

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});
  @override
  Widget build(BuildContext context) {
    final n = context.watch<NoteCenter>().unread;
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
      ),
      icon: Badge(
        isLabelVisible: n > 0,
        label: LText('$n'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});
  void _shop(String category) {
    shopCategory.value = category;
    customerTab.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final catalog = context.watch<Catalog>();
    final user = session.user;
    final offers = catalog.liveOffers.where((o) => o.showOnHome).toList();
    final address =
        user?.addresses.isNotEmpty == true ? user!.addresses.first : null;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    // Fresh produce first, with the remaining full catalogue below the fold.
    final fresh =
        catalog.products.where((p) => p.stock > 0 && p.cat == 'veg').toList();
    fresh.sort((a, b) {
      int rank(Product p) => p.name.toLowerCase().contains('tomato')
          ? 0
          : p.name.toLowerCase().contains('potato')
              ? 1
              : 2;
      return rank(a).compareTo(rank(b));
    });
    final featured = (fresh.isEmpty ? catalog.popular : fresh).take(2).toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          toolbarHeight: 50,
          titleSpacing: 16,
          title: const Logo(size: 19),
          actions: const [LanguageSwitch(), NotificationBell()]),
      body: !catalog.loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
              children: [
                  InkWell(
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AddressesScreen())),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(children: [
                            const Icon(Icons.location_on_rounded,
                                color: kGreen, size: 24),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  const LText('Deliver to',
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: kMuted,
                                          height: 1.2)),
                                  Row(children: [
                                    Flexible(
                                        child: LText(
                                            address == null
                                                ? tr(context,
                                                    'Add a delivery address')
                                                : '${address.area}, Dhaka',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800))),
                                    const Icon(Icons.keyboard_arrow_down,
                                        size: 16)
                                  ]),
                                ])),
                            const Pill('Home delivery',
                                color: kGreen, bg: Color(0xFFDCF3E6)),
                          ]))),
                  const Divider(height: 7, color: kBorder),
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        const Icon(Icons.wb_sunny_rounded,
                            color: Color(0xFFFFBD08), size: 22),
                        const SizedBox(width: 6),
                        Expanded(
                            child: LText(
                                '${tr(context, greeting)}, ${user?.firstName ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800))),
                        const SizedBox(width: 4),
                        Pill(tr(context, '${user?.points ?? 0} points'),
                            icon: Icons.star_rounded,
                            color: kAmber,
                            bg: const Color(0xFFFFF5DA)),
                      ])),
                  InkWell(
                      onTap: () => _shop('all'),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                          height: 42,
                          padding: const EdgeInsets.only(left: 12, right: 4),
                          decoration: BoxDecoration(
                              color: const Color(0xFFEDF5F0),
                              borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            const Icon(Icons.search, color: kMuted, size: 21),
                            const SizedBox(width: 10),
                            const Expanded(
                                child: LText('Search groceries...',
                                    style: TextStyle(
                                        color: kMuted, fontSize: 12))),
                            IconButton(
                                tooltip: tr(context, 'Scan'),
                                icon: const Icon(Icons.qr_code_scanner,
                                    color: kGreen, size: 20),
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const ScannerScreen()))),
                          ]))),
                  if (catalog.error != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child:
                            Note(catalog.error!, color: kRed, bg: kRedLight)),
                  const SizedBox(height: 10),
                  if (offers.isNotEmpty)
                    _OfferCarousel(offers: offers)
                  else
                    _WelcomeBanner(onShop: () => _shop('all')),
                  const SizedBox(height: 10),
                  _CategoryStrip(onSelected: _shop),
                  SectionHeader('Fresh picks for you',
                      action: tr(context, 'View all'),
                      onTap: () => _shop('all')),
                  if (featured.isEmpty)
                    const EmptyState(
                        icon: Icons.shopping_basket_outlined,
                        title: 'No products yet')
                  else
                    ProductGrid(featured),
                  const SizedBox(height: 10),
                  Box(
                      onTap: () => openAssistant(context),
                      color: const Color(0xFFF2E3FF),
                      border: const Color(0xFFEFDEFF),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      child: Row(children: [
                        const Icon(Icons.auto_awesome,
                            size: 20, color: Color(0xFF9236D4)),
                        const SizedBox(width: 8),
                        const Expanded(
                            child: LText('Need a hand with your list?',
                                maxLines: 2,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600))),
                        const SizedBox(width: 4),
                        const LText('Ask Bazar-Sodai AI',
                            style: TextStyle(
                                fontSize: 10,
                                color: kGreen,
                                fontWeight: FontWeight.w800)),
                        const Icon(Icons.arrow_forward, size: 14, color: kGreen)
                      ])),
                  if (catalog.deals.isNotEmpty) ...[
                    SectionHeader('Deals for you',
                        action: tr(context, 'View all'),
                        onTap: () => _shop('deals')),
                    ProductRow(catalog.deals.take(10).toList())
                  ],
                  BuyAgain(uid: session.uid),
                  const SectionHeader('Popular now'),
                  ProductGrid(catalog.popular.take(12).toList()),
                ]),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.onSelected});
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 21) / 4;
        final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
        return SizedBox(
            height: 90 + (scale - 1) * 35,
            child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 8,
                separatorBuilder: (_, i) => const SizedBox(width: 7),
                itemBuilder: (context, index) {
                  final ids = [
                    'veg',
                    'rice',
                    'meat',
                    'dairy',
                    'snacks',
                    'bev',
                    'care',
                    'home'
                  ];
                  final colors = [
                    const Color(0xFFE0F1D1),
                    const Color(0xFFFFE7D2),
                    const Color(0xFFF0DFFA),
                    const Color(0xFFDDF1ED),
                    const Color(0xFFFFE9D4),
                    const Color(0xFFE9E3FF),
                    const Color(0xFFFFE0E6),
                    const Color(0xFFDEEAF6)
                  ];
                  final titles = [
                    'Vegetables',
                    'Rice & grains',
                    'Fish & meat',
                    'Dairy',
                    'Snacks',
                    'Beverages',
                    'Personal Care',
                    'Household'
                  ];
                  final id = ids[index];
                  return InkWell(
                      onTap: () => onSelected(id),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                          width: width,
                          padding: const EdgeInsets.fromLTRB(4, 3, 4, 5),
                          decoration: BoxDecoration(
                              color: colors[index],
                              borderRadius: BorderRadius.circular(12)),
                          child: Column(children: [
                            Expanded(
                                child: Image.asset(categoryAsset(id),
                                    fit: BoxFit.contain,
                                    width: double.infinity)),
                            LText(titles[index],
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 9.5,
                                    height: 1.15,
                                    fontWeight: FontWeight.w700))
                          ])));
                }));
      });
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.onShop});
  final VoidCallback onShop;
  @override
  Widget build(BuildContext context) => Container(
      height: 172,
      decoration:
          BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
            right: -28,
            bottom: 0,
            top: 0,
            width: 190,
            child: Image.asset('assets/images/offer_basket.png',
                fit: BoxFit.contain)),
        Positioned.fill(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
          kGreen,
          kGreen.withValues(alpha: .92),
          Colors.transparent
        ], stops: const [
          0,
          .45,
          .85
        ])))),
        Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
                width: 190,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const LText('Fresh groceries, delivered.',
                          style: TextStyle(
                              fontSize: 23,
                              height: 1.15,
                              color: Colors.white,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 10),
                      FilledButton(
                          onPressed: onShop,
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 32),
                              backgroundColor: kYellow,
                              foregroundColor: kGreenDark),
                          child: const LText('Start shopping',
                              style: TextStyle(fontSize: 11))),
                    ]))),
      ]));
}

class _OfferCarousel extends StatefulWidget {
  const _OfferCarousel({required this.offers});
  final List<Offer> offers;
  @override
  State<_OfferCarousel> createState() => _OfferCarouselState();
}

class _OfferCarouselState extends State<_OfferCarousel> {
  int page = 0;
  @override
  Widget build(BuildContext context) => Column(
        children: [
          SizedBox(
            height: 180 +
                (MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0) -
                        1) *
                    65,
            child: PageView.builder(
              itemCount: widget.offers.length,
              onPageChanged: (value) => setState(() => page = value),
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.only(right: 3),
                child: OfferBanner(
                  offer: widget.offers[index],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          OfferProductsScreen(offerId: widget.offers[index].id),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.offers.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < widget.offers.length; index++)
                    Container(
                      width: index == page ? 20 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == page ? kGreen : kBorder,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
}

class OfferProductsScreen extends StatelessWidget {
  const OfferProductsScreen({super.key, required this.offerId});
  final String offerId;
  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    final matches = catalog.offers.where((o) => o.id == offerId);
    final offer = matches.isEmpty ? null : matches.first;
    return Scaffold(
      appBar: AppBar(
        title: LText(
          offer == null ? tr(context, 'Offers') : offerTitle(context, offer),
        ),
        actions: const [LanguageSwitch()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (offer == null || !offer.isLive)
            const Note('This offer is not active right now.')
          else ...[
            OfferBanner(offer: offer),
            const SizedBox(height: 16),
            ProductGrid(catalog.products.where(offer.covers).toList()),
          ],
        ],
      ),
    );
  }
}

/// "Buy again" from the customer's own purchase history.
class BuyAgain extends StatelessWidget {
  const BuyAgain({super.key, required this.uid});
  final String uid;
  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) return const SizedBox();
    final cat = context.watch<Catalog>();
    return StreamBuilder(
      stream: Repo.orders.where('uid', isEqualTo: uid).snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox();
        final counts = <String, int>{};
        for (final d in snap.data!.docs) {
          final o = AppOrder.fromMap(d.id, d.data());
          if (o.status == 'cancelled') continue;
          for (final i in o.items) {
            counts[i.pid] = (counts[i.pid] ?? 0) + i.qty;
          }
        }
        final ids = counts.keys.toList()
          ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
        final list = ids.map(cat.byId).whereType<Product>().toList();
        if (list.isEmpty) return const SizedBox();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('Buy again'),
            ProductRow(list.take(10).toList()),
          ],
        );
      },
    );
  }
}

class ShopTab extends StatefulWidget {
  const ShopTab({super.key});
  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  final q = TextEditingController();

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    return ValueListenableBuilder<String>(
      valueListenable: shopCategory,
      builder: (context, c, _) {
        final list = c == 'deals'
            ? cat.deals.where((p) => cat.search(q.text).contains(p)).toList()
            : cat.search(q.text, cat: c);
        return Scaffold(
          appBar: AppBar(
            title: const LText('Shop'),
            actions: const [LanguageSwitch(), NotificationBell()],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: q,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: tr(
                    context,
                    'Search name, brand, Product ID, barcode',
                  ),
                  suffixIcon: q.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => q.clear()),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final e in [
                      ('all', 'All'),
                      ('deals', 'Deals'),
                      ...cats.map((x) => (x.id, x.short)),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: LText(e.$2),
                          selected: c == e.$1,
                          onSelected: (_) => shopCategory.value = e.$1,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              LText(
                '${list.length} products',
                style: const TextStyle(color: kMuted),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.search_off,
                  title: 'Nothing found',
                  subtitle:
                      'Try another word, a Product ID like P1026, or scan the barcode.',
                )
              else
                ProductGrid(list),
            ],
          ),
        );
      },
    );
  }
}
