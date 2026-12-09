// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/language.dart';
import '../../state/favorites.dart';
import '../../state/session.dart';
import '../../core/utils.dart';
import '../../state/cart.dart';
import '../../state/catalog.dart';
import '../../widgets/common.dart';

void openProduct(BuildContext context, String id) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => ProductScreen(id: id)));

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.id});
  final String id;
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  int qty = 1;

  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    final cart = context.watch<CartState>();
    final p = cat.byId(widget.id);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.search_off,
          title: 'Product not found',
          subtitle: 'It may have been removed by the store.',
        ),
      );
    }
    final offer = cat.offerFor(p);
    final inCart = cart.qty(p.id);
    final maxQ = p.stock - inCart;
    if (qty > maxQ && maxQ > 0) qty = maxQ;
    final c = catOf(p.cat);
    return Scaffold(
      appBar: AppBar(
        title: LText(c.short),
        actions: [
          IconButton(
            tooltip: 'Show barcode',
            icon: const Icon(Icons.qr_code_2),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BarcodeFullScreen(id: p.id)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: ProductThumb(p, size: 180)),
          const SizedBox(height: 16),
          LText(
            productName(context, p),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          LText('${p.unit} · ${c.name}', style: const TextStyle(color: kMuted)),
          const SizedBox(height: 12),
          PriceText(p, big: true),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StockText(p),
              if (inCart > 0)
                Pill(
                  '$inCart in your cart',
                  icon: Icons.shopping_cart,
                  color: kBlue,
                  bg: kBlueLight,
                ),
            ],
          ),
          if (offer != null) ...[
            const SizedBox(height: 14),
            Box(
              color: kRedLight,
              border: const Color(0xFFF5C6C6),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department, color: kRed),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LText(
                      '${offer.title}: ${offer.pct}% off',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: kRed,
                      ),
                    ),
                  ),
                  Countdown(
                    offer.end,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: kRed,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SectionHeader('Product ID & barcode'),
          Box(
            child: Column(
              children: [
                InfoRow('Product ID', p.id, bold: true),
                InfoRow('Barcode (EAN-13)', p.barcode),
                const SizedBox(height: 10),
                BarcodeView(p.barcode, width: 260, height: 90),
                const SizedBox(height: 6),
                const LText(
                  'Scan this from the other phone to open this product.',
                  style: TextStyle(color: kMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (p.desc.isNotEmpty) ...[
            const SectionHeader('About this product'),
            LText(
              language(context).isBangla && p.descBn.isNotEmpty
                  ? p.descBn
                  : p.desc,
              style: const TextStyle(height: 1.45),
            ),
          ],
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: kBorder)),
          ),
          child: p.stock <= 0
              ? const FilledButton(
                  onPressed: null,
                  child: LText('Out of stock'),
                )
              : Row(
                  children: [
                    _Stepper(
                      qty: qty,
                      onMinus: qty > 1 ? () => setState(() => qty--) : null,
                      onPlus: qty < maxQ ? () => setState(() => qty++) : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BusyButton(
                        icon: Icons.add_shopping_cart,
                        label: maxQ <= 0
                            ? 'All stock is in your cart'
                            : 'Add ${money(cat.finalPrice(p) * qty)}',
                        onPressed: maxQ <= 0
                            ? null
                            : () async {
                                final err = await context.read<CartState>().add(
                                      p,
                                      by: qty,
                                    );
                                if (!context.mounted) return;
                                toast(
                                  context,
                                  err ?? 'Added $qty x ${p.fullName}',
                                  error: err != null,
                                );
                                if (err == null) setState(() => qty = 1);
                              },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.qty, this.onMinus, this.onPlus});
  final int qty;
  final VoidCallback? onMinus, onPlus;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          border: Border.all(color: kBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(onPressed: onMinus, icon: const Icon(Icons.remove)),
            LText(
              '$qty',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            IconButton(onPressed: onPlus, icon: const Icon(Icons.add)),
          ],
        ),
      );
}

class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.qty, this.onMinus, this.onPlus});
  final int qty;
  final VoidCallback? onMinus, onPlus;
  @override
  Widget build(BuildContext context) =>
      _Stepper(qty: qty, onMinus: onMinus, onPlus: onPlus);
}

/// Big barcode on a white screen - open on one phone, scan with the other.
class BarcodeFullScreen extends StatelessWidget {
  const BarcodeFullScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    final p = cat.byId(id);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const LText('Product barcode')),
      body: p == null
          ? const EmptyState(icon: Icons.search_off, title: 'Product not found')
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LText(
                      productName(context, p),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    LText(p.unit, style: const TextStyle(color: kMuted)),
                    const SizedBox(height: 24),
                    BarcodeView(p.barcode, width: 320, height: 150),
                    const SizedBox(height: 18),
                    LText(
                      'Product ID: ${p.id}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    LText(
                      'Price: ${money(cat.finalPrice(p))}   ·   Stock: ${p.stock}',
                      style: const TextStyle(color: kMuted),
                    ),
                    const SizedBox(height: 24),
                    const Note(
                      'Turn screen brightness up, then scan this barcode with the Scan tab on the other phone.',
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// Every product with its generated barcode (for testing the scanner / printing labels).
class BarcodeSheetScreen extends StatefulWidget {
  const BarcodeSheetScreen({super.key});
  @override
  State<BarcodeSheetScreen> createState() => _BarcodeSheetScreenState();
}

class _BarcodeSheetScreenState extends State<BarcodeSheetScreen> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    final list = cat.search(q)..sort((a, b) => a.id.compareTo(b.id));
    return Scaffold(
      appBar: AppBar(title: LText('Product barcodes (${cat.products.length})')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: tr(context, 'Search name, Product ID or barcode'),
            ),
            onChanged: (v) => setState(() => q = v),
          ),
          const SizedBox(height: 10),
          const Note(
            'Every product has a unique EAN-13 barcode. Open this page on one phone and scan with the other phone. Tap a card for a bigger barcode.',
          ),
          const SizedBox(height: 12),
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Box(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BarcodeFullScreen(id: p.id),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LText(
                            productName(context, p),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          LText(
                            '${p.unit} · ${p.id}',
                            style: const TextStyle(
                              color: kMuted,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          LText(
                            money(cat.finalPrice(p)),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    BarcodeView(p.barcode, width: 150, height: 64),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SavedProductsScreen extends StatelessWidget {
  const SavedProductsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = SavedProducts.forUser(context.watch<Session>().uid);
    final catalog = context.watch<Catalog>();
    return Scaffold(
        appBar: AppBar(title: const LText('Saved products')),
        body: AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              final products =
                  catalog.products.where((p) => store.contains(p.id)).toList();
              return ListView(padding: const EdgeInsets.all(14), children: [
                if (products.isEmpty)
                  const EmptyState(
                      icon: Icons.favorite_border,
                      title: 'No saved products yet')
                else
                  ProductGrid(products),
              ]);
            }));
  }
}
