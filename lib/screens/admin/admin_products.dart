import 'dart:typed_data';

// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/language.dart';
import '../../widgets/media_widgets.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../state/admin_data.dart';
import '../../state/catalog.dart';
import '../../widgets/common.dart';
import '../customer/product_screens.dart';
import 'admin_shell.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});
  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  String q = '';
  bool lowOnly = false;
  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    var list = cat.search(q)..sort((a, b) => a.id.compareTo(b.id));
    if (lowOnly) list = list.where((p) => p.stock <= 5).toList();
    return Scaffold(
      appBar: AppBar(
        title: LText('Products (${cat.products.length})'),
        actions: [
          const LanguageSwitch(),
          IconButton(
            tooltip: 'Scan to edit',
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => adminScan(context),
          ),
          IconButton(
            tooltip: 'Barcode labels',
            icon: const Icon(Icons.qr_code_2),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BarcodeSheetScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProductFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const LText('Add product'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          TextField(
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: tr(context, 'Name, Product ID or barcode'),
            ),
            onChanged: (v) => setState(() => q = v),
          ),
          const SizedBox(height: 8),
          FilterChip(
            label: LText('Low stock only (${cat.lowStock.length})'),
            selected: lowOnly,
            onSelected: (v) => setState(() => lowOnly = v),
          ),
          const SizedBox(height: 8),
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Box(
                padding: const EdgeInsets.all(10),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductFormScreen(product: p),
                  ),
                ),
                child: Row(
                  children: [
                    ProductThumb(p, size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LText(
                            p.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          LText(
                            '${p.id} · ${p.barcode}',
                            style: const TextStyle(color: kMuted, fontSize: 12),
                          ),
                          const SizedBox(height: 2),
                          PriceText(p),
                        ],
                      ),
                    ),
                    StockText(p),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Add / edit a product. Product ID and EAN-13 barcode are generated automatically.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});
  final Product? product;
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController id,
      barcode,
      brand,
      name,
      unit,
      price,
      disc,
      stock,
      desc,
      kw,
      nameBn,
      descBn,
      imageUrl;
  String catId = 'rice';
  Uint8List? photo;
  bool removedPhoto = false, photoBusy = false;

  bool get editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    final cat = context.read<Catalog>();
    id = TextEditingController(
      text: p?.id ?? Repo.nextProductId(cat.products.map((e) => e.id)),
    );
    barcode = TextEditingController(
      text: p?.barcode ??
          Repo.nextBarcode(cat.products.map((e) => e.barcode).toSet()),
    );
    brand = TextEditingController(text: p?.brand ?? '');
    name = TextEditingController(text: p?.name ?? '');
    nameBn = TextEditingController(text: p?.nameBn ?? '');
    descBn = TextEditingController(text: p?.descBn ?? '');
    imageUrl = TextEditingController(text: p?.imageUrl ?? '');
    unit = TextEditingController(text: p?.unit ?? '');
    price = TextEditingController(text: p == null ? '' : '${p.price}');
    disc = TextEditingController(text: p?.disc == null ? '' : '${p!.disc}');
    stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    desc = TextEditingController(text: p?.desc ?? '');
    kw = TextEditingController(text: p?.kw.join(' ') ?? '');
    catId = p?.cat ?? 'rice';
    barcode.addListener(() => setState(() {}));
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    final cat = context.read<Catalog>();
    final code = barcode.text.trim();
    final pid = id.text.trim().toUpperCase();
    if (!editing && cat.byId(pid) != null)
      throw AppException('Product ID $pid already exists.');
    final clash =
        cat.products.where((x) => x.barcode == code && x.id != pid).toList();
    if (clash.isNotEmpty)
      throw AppException('Barcode already used by ${clash.first.fullName}.');
    final old = widget.product;
    final p = Product(
      id: pid,
      brand: brand.text.trim(),
      name: name.text.trim(),
      nameBn: nameBn.text.trim(),
      descBn: descBn.text.trim(),
      imageUrl: imageUrl.text.trim(),
      imageVersion: photo != null
          ? DateTime.now().microsecondsSinceEpoch
          : removedPhoto
              ? 0
              : old?.imageVersion ?? 0,
      unit: unit.text.trim(),
      cat: catId,
      desc: desc.text.trim(),
      barcode: code,
      price: int.parse(price.text.trim()),
      disc: disc.text.trim().isEmpty ? null : int.parse(disc.text.trim()),
      stock: int.parse(stock.text.trim()),
      pop: old?.pop ?? 50,
      sold: old?.sold ?? 0,
      kw: kw.text
          .trim()
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList(),
    );
    final oldFinal = old == null ? null : cat.finalPrice(old);
    await Repo.saveProduct(p, photo: photo, removePhoto: removedPhoto);
    // Price-drop message to customers who bought this product before.
    if (oldFinal != null) {
      final newFinal = cat.finalPrice(p);
      if (newFinal < oldFinal && mounted) {
        final buyers = context
            .read<AdminData>()
            .orders
            .where(
              (o) =>
                  o.status != 'cancelled' && o.items.any((i) => i.pid == p.id),
            )
            .map((o) => o.uid)
            .toSet();
        for (final uid in buyers) {
          await Repo.notify(
            uid,
            'Price drop: ${p.fullName}',
            'You bought this before. Now ${money(newFinal)} (was ${money(oldFinal)}).',
            type: 'price',
            ref: '',
          );
        }
        if (mounted)
          toast(
            context,
            'Saved. Price-drop message sent to ${buyers.length} past buyers.',
          );
      }
    }
    // Back in stock message.
    if (old != null && old.stock <= 0 && p.stock > 0) {
      await Repo.notify(
        'all',
        'Back in stock: ${p.fullName}',
        'Now available at ${money(p.disc ?? p.price)}.',
        type: 'promo',
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    for (final controller in [
      id,
      barcode,
      brand,
      name,
      unit,
      price,
      disc,
      stock,
      desc,
      kw,
      nameBn,
      descBn,
      imageUrl,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _int(String? v, {bool optional = false, int min = 0}) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return optional ? null : 'Required';
    final n = int.tryParse(s);
    if (n == null || n < min) return 'Whole number ≥ $min';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final code = barcode.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: LText(editing ? 'Edit product' : 'Add product'),
        actions: [
          const LanguageSwitch(),
          if (editing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, color: kRed),
              onPressed: () async {
                if (!await confirmDialog(
                  context,
                  'Delete product?',
                  '${widget.product!.fullName} will be removed from the store.',
                  ok: 'Delete',
                  danger: true,
                )) return;
                await Repo.deleteProduct(widget.product!.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PhotoEditor(
              label: 'Product photo',
              id: 'product_${id.text.trim()}',
              version: removedPhoto ? 0 : widget.product?.imageVersion ?? 0,
              data: photo,
              url: imageUrl.text,
              asset:
                  widget.product == null ? '' : productAsset(widget.product!),
              onBusy: (value) => setState(() => photoBusy = value),
              onChanged: (bytes) => setState(() {
                photo = bytes;
                removedPhoto = false;
                imageUrl.clear();
              }),
              onRemove: () => setState(() {
                photo = null;
                removedPhoto = true;
                imageUrl.clear();
              }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: imageUrl,
              decoration: InputDecoration(
                labelText: tr(context, 'Image URL (optional)'),
                hintText: tr(context, 'Paste an HTTPS image link'),
              ),
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() {
                photo = null;
                removedPhoto = true;
              }),
              validator: (v) => (v ?? '').trim().isEmpty ||
                      (Uri.tryParse(v!.trim())?.scheme == 'https' &&
                          (Uri.tryParse(v.trim())?.host.isNotEmpty ?? false))
                  ? null
                  : tr(context, 'Paste an HTTPS image link'),
            ),
            const SizedBox(height: 12),
            Box(
              child: Column(
                children: [
                  BarcodeView(code, width: 260, height: 90),
                  const SizedBox(height: 4),
                  LText(
                    isEan13(code)
                        ? 'Valid EAN-13 barcode'
                        : 'Not a valid EAN-13 (Code-128 will be used)',
                    style: TextStyle(
                      color: isEan13(code) ? kGreen : kAmber,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: id,
                    enabled: !editing,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Product ID'),
                    ),
                    validator: (v) => RegExp(
                      r'^P\d{4,}$',
                      caseSensitive: false,
                    ).hasMatch((v ?? '').trim())
                        ? null
                        : 'Like P1041',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: barcode,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Barcode'),
                      suffixIcon: IconButton(
                        tooltip: 'Generate new barcode',
                        icon: const Icon(Icons.autorenew),
                        onPressed: () => barcode.text = Repo.nextBarcode(
                          context
                              .read<Catalog>()
                              .products
                              .map((e) => e.barcode)
                              .toSet(),
                        ),
                      ),
                    ),
                    validator: (v) => RegExp(r'^[0-9A-Za-z-]{6,20}$')
                            .hasMatch((v ?? '').trim())
                        ? null
                        : '6-20 digits/letters',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: brand,
              decoration: InputDecoration(
                labelText: tr(context, 'Brand (optional)'),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: name,
              decoration: InputDecoration(
                labelText: tr(context, 'Product name'),
              ),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: nameBn,
              decoration: InputDecoration(
                labelText: tr(context, 'পণ্যের বাংলা নাম (ঐচ্ছিক)'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: unit,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Unit (1 kg, 500 ml)'),
                    ),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PickerField(
                    label: 'Category',
                    value: catOf(catId).short,
                    options: cats.map((c) => c.short).toList(),
                    onChanged: (v) => setState(
                      () => catId = cats.firstWhere((c) => c.short == v).id,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Price ৳'),
                    ),
                    validator: (v) => _int(v, min: 1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: disc,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Sale price ৳ (optional)'),
                    ),
                    validator: (v) {
                      final e = _int(v, optional: true, min: 1);
                      if (e != null) return e;
                      if ((v ?? '').trim().isEmpty) return null;
                      final pr = int.tryParse(price.text.trim()) ?? 0;
                      return int.parse(v!.trim()) >= pr
                          ? 'Must be lower than price'
                          : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: stock,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr(context, 'Stock quantity'),
              ),
              validator: (v) => _int(v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: kw,
              decoration: InputDecoration(
                labelText: tr(
                  context,
                  'Search keywords (space separated, Bangla ok)',
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: desc,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: tr(context, 'Description'),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: descBn,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: tr(context, 'বাংলা বিবরণ (ঐচ্ছিক)'),
              ),
            ),
            const SizedBox(height: 16),
            BusyButton(
              label: editing ? 'Save changes' : 'Add product',
              icon: Icons.save,
              onPressed: photoBusy ? null : _save,
            ),
            const SizedBox(height: 10),
            const Note(
              'Customers see changes instantly. Lowering the price sends a price-drop message to past buyers; restocking an out-of-stock item notifies everyone. If a Dhamaka offer is live, customers pay the lower offer price.',
            ),
          ],
        ),
      ),
    );
  }
}
