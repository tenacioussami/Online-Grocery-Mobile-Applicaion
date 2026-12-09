import 'dart:async';
import 'dart:math';

import 'package:barcode_widget/barcode_widget.dart';
// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/config.dart';
import '../core/language.dart';
import 'media_widgets.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../screens/customer/product_screens.dart';
import '../state/cart.dart';
import '../state/session.dart';
import '../state/favorites.dart';
import '../state/catalog.dart';

// ------------------------------------------------------------------ basics
class Box extends StatelessWidget {
  const Box({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = Colors.white,
    this.onTap,
    this.border = kBorder,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}

class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.color = kGreenDark,
    this.bg = kGreenLight,
    this.icon,
  });
  final String text;
  final Color color, bg;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(icon, size: 14, color: color),
              ),
            LText(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 22, this.light = false});
  final double size;
  final bool light;
  @override
  Widget build(BuildContext context) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(size * .22),
            decoration: BoxDecoration(
              color: light ? Colors.white : kGreen,
              borderRadius: BorderRadius.circular(size * .4),
            ),
            child: Icon(
              Icons.shopping_basket_rounded,
              size: size,
              color: light ? kGreen : kYellow,
            ),
          ),
          SizedBox(width: size * .35),
          LText(
            'Bazar-Sodai',
            style: TextStyle(
              fontSize: size * 1.05,
              fontWeight: FontWeight.w900,
              color: light ? Colors.white : kGreen,
              letterSpacing: -.5,
            ),
          ),
        ],
      ));
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Row(
          children: [
            Expanded(
              child: LText(
                title,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
            if (action != null)
              TextButton(onPressed: onTap, child: LText(action!)),
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String title, subtitle;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: kGreenLight,
                child: Icon(icon, size: 36, color: kGreen),
              ),
              const SizedBox(height: 16),
              LText(
                title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              if (subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: LText(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kMuted),
                  ),
                ),
              if (action != null)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child:
                      FilledButton(onPressed: onAction, child: LText(action!)),
                ),
            ],
          ),
        ),
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.color,
  });
  final String label, value;
  final bool bold;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LText(
                label,
                style: TextStyle(
                  color: bold ? kText : kMuted,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: LText(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  fontSize: bold ? 16 : 14,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      );
}

class Note extends StatelessWidget {
  const Note(
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.color = kBlue,
    this.bg = kBlueLight,
  });
  final String text;
  final IconData icon;
  final Color color, bg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: LText(
                text,
                style: TextStyle(color: color, fontSize: 13.5, height: 1.35),
              ),
            ),
          ],
        ),
      );
}

// ------------------------------------------------------------------ feedback
void toast(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(
    SnackBar(
      content: LText(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? kRed : kText,
    ),
  );
}

/// Shows a code the way an SMS would arrive (real SMS needs a paid gateway).
void showSms(BuildContext context, String title, String body) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 12),
      backgroundColor: const Color(0xFF263238),
      content: Row(
        children: [
          const Icon(Icons.sms, color: kYellow),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LText(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                LText(body, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
      action: SnackBarAction(label: 'OK', textColor: kYellow, onPressed: () {}),
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String body, {
  String ok = 'Yes',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: LText(title),
      content: LText(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const LText('No'),
        ),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: kRed) : null,
          onPressed: () => Navigator.pop(c, true),
          child: LText(ok),
        ),
      ],
    ),
  );
  return r == true;
}

Future<String?> askText(
  BuildContext context,
  String title, {
  String hint = '',
  String ok = 'Submit',
  bool requiredText = true,
}) async {
  final ctl = TextEditingController();
  final r = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: LText(title),
      content: TextField(
        controller: ctl,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const LText('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (requiredText && ctl.text.trim().isEmpty) return;
            Navigator.pop(c, ctl.text.trim());
          },
          child: LText(ok),
        ),
      ],
    ),
  );
  return r;
}

/// Button that shows a spinner while the async action runs and shows any error.
class BusyButton extends StatefulWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
    this.color,
    this.expand = true,
  });
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final bool outlined, expand;
  final Color? color;
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool busy = false;

  Future<void> _run() async {
    if (busy || widget.onPressed == null) return;
    setState(() => busy = true);
    try {
      await widget.onPressed!();
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(widget.icon, size: 20),
                ),
              Flexible(
                child: LText(widget.label, overflow: TextOverflow.ellipsis),
              ),
            ],
          );
    final onTap = widget.onPressed == null || busy ? null : _run;
    final btn = widget.outlined
        ? OutlinedButton(
            onPressed: onTap,
            style: widget.color == null
                ? null
                : OutlinedButton.styleFrom(foregroundColor: widget.color),
            child: child,
          )
        : FilledButton(
            onPressed: onTap,
            style: widget.color == null
                ? null
                : FilledButton.styleFrom(backgroundColor: widget.color),
            child: child,
          );
    return widget.expand ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// Simple bottom-sheet picker (works on every Flutter version).
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
  });
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final r = await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (c) => SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(c).size.height * .7,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: LText(
                        label,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    for (final o in options)
                      ListTile(
                        title: LText(o),
                        trailing: o == value
                            ? const Icon(Icons.check_circle, color: kGreen)
                            : null,
                        onTap: () => Navigator.pop(c, o),
                      ),
                  ],
                ),
              ),
            ),
          );
          if (r != null) onChanged(r);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon),
            suffixIcon: const Icon(Icons.expand_more),
          ),
          child: LText(
            value ?? 'Select',
            style:
                TextStyle(color: value == null ? kMuted : kText, fontSize: 16),
          ),
        ),
      );
}

class SelectTile extends StatelessWidget {
  const SelectTile({
    super.key,
    required this.selected,
    required this.title,
    this.subtitle = '',
    this.icon,
    this.onTap,
    this.trailing,
  });
  final bool selected;
  final String title, subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Box(
          onTap: onTap,
          border: selected ? kGreen : kBorder,
          color: selected ? const Color(0xFFF3FAF5) : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: selected ? kGreen : kMuted),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      LText(
                        subtitle,
                        style: const TextStyle(color: kMuted, fontSize: 13),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? kGreen : kMuted,
              ),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------ products
class ProductThumb extends StatelessWidget {
  const ProductThumb(this.p, {super.key, this.size = 64});
  final Product p;
  final double size;
  @override
  Widget build(BuildContext context) {
    final category = catOf(p.cat);
    return Semantics(
      label: productName(context, p),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: size,
          height: size,
          child: MediaPhoto(
            id: 'product_${p.id}',
            version: p.imageVersion,
            url: p.imageUrl,
            asset: productAsset(p),
            fit: BoxFit.contain,
            fallback: ColoredBox(
              color: category.tint,
              child: Center(
                child: Icon(
                  category.icon,
                  color: category.ink,
                  size: size * .45,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PriceText extends StatelessWidget {
  const PriceText(this.p, {super.key, this.big = false});
  final Product p;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final cat = context.watch<Catalog>();
    final f = cat.finalPrice(p);
    final off = f < p.price;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 2,
      children: [
        LText(
          money(f),
          style: TextStyle(
            fontSize: big ? 26 : 15,
            fontWeight: FontWeight.w900,
            color: kGreenDark,
          ),
        ),
        if (off)
          LText(
            money(p.price),
            style: TextStyle(
              fontSize: big ? 15 : 10,
              color: kMuted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        if (off && big) Pill('-${cat.offPct(p)}%', color: kRed, bg: kRedLight),
      ],
    );
  }
}

class StockText extends StatelessWidget {
  const StockText(this.p, {super.key});
  final Product p;
  @override
  Widget build(BuildContext context) {
    if (p.stock <= 0)
      return const Pill('Out of stock', color: kRed, bg: kRedLight);
    if (p.stock <= 5)
      return Pill('Only ${p.stock} left', color: kAmber, bg: kAmberLight);
    return Pill('In stock (${p.stock})', icon: Icons.check);
  }
}

Future<void> addToCart(BuildContext context, Product p) async {
  final err = await context.read<CartState>().add(p);
  if (!context.mounted) return;
  toast(context, err ?? '${p.fullName} added to cart', error: err != null);
}

class ProductCard extends StatelessWidget {
  const ProductCard(this.p, {super.key});
  final Product p;
  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    final pct = catalog.offPct(p);
    return Box(
        padding: const EdgeInsets.all(9),
        onTap: () => openProduct(context, p.id),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            Center(child: ProductThumb(p, size: 92)),
            if (pct > 0)
              Positioned(
                  left: 0,
                  top: 0,
                  child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                          color: const Color(0xFFF1512D),
                          borderRadius: BorderRadius.circular(6)),
                      child: LText('-$pct%',
                          style: const TextStyle(
                              fontSize: 10,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)))),
            Positioned(
                right: -6, top: -7, child: FavoriteButton(productId: p.id)),
          ]),
          const SizedBox(height: 6),
          LText(productName(context, p),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11.5, height: 1.18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          LText(p.unit,
              maxLines: 1,
              style:
                  const TextStyle(color: kMuted, fontSize: 10.5, height: 1.2)),
          const Spacer(),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: PriceText(p)),
            const SizedBox(width: 3),
            SizedBox(
                width: 30,
                height: 30,
                child: IconButton.filled(
                    tooltip: tr(
                        context, p.stock <= 0 ? 'Out of stock' : 'Add to cart'),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    style: IconButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7))),
                    onPressed:
                        p.stock <= 0 ? null : () => addToCart(context, p),
                    icon: const Icon(Icons.add, size: 20))),
          ]),
        ]));
  }
}

class ProductGrid extends StatelessWidget {
  const ProductGrid(this.products, {super.key});
  final List<Product> products;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 310
              ? 1
              : constraints.maxWidth > 850
                  ? 4
                  : constraints.maxWidth > 600
                      ? 3
                      : 2;
          final height = 210.0 +
              max(0.0, MediaQuery.textScalerOf(context).scale(16) - 16) * 5;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: height,
            ),
            itemBuilder: (c, i) => ProductCard(products[i]),
          );
        },
      );
}

class ProductRow extends StatelessWidget {
  const ProductRow(this.products, {super.key});
  final List<Product> products;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 210.0 +
            max(0.0, MediaQuery.textScalerOf(context).scale(16) - 16) * 5,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: products.length,
          separatorBuilder: (c, i) => const SizedBox(width: 10),
          itemBuilder: (c, i) =>
              SizedBox(width: 168, child: ProductCard(products[i])),
        ),
      );
}

/// EAN-13 barcode image for a product (falls back to Code-128 for other codes).
class BarcodeView extends StatelessWidget {
  const BarcodeView(this.code, {super.key, this.width = 240, this.height = 90});
  final String code;
  final double width, height;
  @override
  Widget build(BuildContext context) {
    if (code.isEmpty)
      return const LText('No barcode', style: TextStyle(color: kMuted));
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(8),
      child: BarcodeWidget(
        barcode: isEan13(code) ? Barcode.ean13() : Barcode.code128(),
        data: code,
        width: width,
        height: height,
        drawText: true,
        style: const TextStyle(
          fontSize: 15,
          letterSpacing: 1.5,
          color: Colors.black,
        ),
        errorBuilder: (c, err) => LText(
          'Invalid barcode: $code',
          style: const TextStyle(color: kRed),
        ),
      ),
    );
  }
}

class Countdown extends StatefulWidget {
  const Countdown(this.end, {super.key, this.style});
  final DateTime end;
  final TextStyle? style;
  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var d = widget.end.difference(DateTime.now());
    if (d.isNegative) d = Duration.zero;
    String two(int v) => v.toString().padLeft(2, '0');
    final days = d.inDays;
    final txt =
        '${days > 0 ? '${days}d ' : ''}${two(d.inHours % 24)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    return LText(
      language(context)
          .digits(txt)
          .replaceAll('d ', language(context).isBangla ? ' দিন ' : 'd '),
      style: widget.style ?? const TextStyle(fontWeight: FontWeight.w800),
    );
  }
}

// ------------------------------------------------------------------ orders
(Color, Color) statusColors(String s) {
  switch (s) {
    case 'placed':
      return (kBlue, kBlueLight);
    case 'confirmed':
    case 'packed':
      return (kAmber, kAmberLight);
    case 'out':
    case 'ready':
      return (const Color(0xFF6A1B9A), const Color(0xFFF3E5F5));
    case 'delivered':
    case 'collected':
    case 'completed':
    case 'approved':
      return (kGreenDark, kGreenLight);
    case 'cancelled':
    case 'rejected':
      return (kRed, kRedLight);
  }
  return (kAmber, kAmberLight);
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.refund = false});
  final String status;
  final bool refund;
  @override
  Widget build(BuildContext context) {
    final (fg, bg) = statusColors(status);
    return Pill(
      refund ? refundLabel(status) : statusLabel(status),
      color: fg,
      bg: bg,
    );
  }
}

class StatusTimeline extends StatelessWidget {
  const StatusTimeline(this.o, {super.key});
  final AppOrder o;
  @override
  Widget build(BuildContext context) {
    if (o.status == 'cancelled') {
      return Note(
        'Cancelled${o.cancelReason.isEmpty ? '' : ': ${o.cancelReason}'}',
        icon: Icons.cancel_outlined,
        color: kRed,
        bg: kRedLight,
      );
    }
    final flow = o.flow;
    final cur = flow.indexOf(o.status);
    return Column(
      children: [
        for (var i = 0; i < flow.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Icon(
                    i <= cur
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: i <= cur ? kGreen : kBorder,
                    size: 24,
                  ),
                  if (i < flow.length - 1)
                    Container(
                      width: 2,
                      height: 26,
                      color: i < cur ? kGreen : kBorder,
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: LText(
                          statusLabel(flow[i]),
                          style: TextStyle(
                            fontWeight:
                                i == cur ? FontWeight.w800 : FontWeight.w500,
                            color: i <= cur ? kText : kMuted,
                          ),
                        ),
                      ),
                      if (o.timeOf(flow[i]) != null)
                        LText(
                          fTime(o.timeOf(flow[i])!),
                          style: const TextStyle(color: kMuted, fontSize: 12.5),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class BillBox extends StatelessWidget {
  const BillBox({
    super.key,
    required this.sub,
    required this.discount,
    required this.fee,
    required this.points,
    required this.total,
    this.delivery = true,
  });
  final int sub, discount, fee, points, total;
  final bool delivery;
  @override
  Widget build(BuildContext context) => Column(
        children: [
          InfoRow('Subtotal', money(sub)),
          if (discount > 0)
            InfoRow('Discount (offers)', '-${money(discount)}', color: kRed),
          if (delivery)
            InfoRow(
              'Delivery fee',
              fee == 0 ? 'FREE' : money(fee),
              color: fee == 0 ? kGreen : null,
            ),
          if (points > 0)
            InfoRow('Points used', '-${money(points)}', color: kGreen),
          const Divider(height: 18),
          InfoRow('Total', money(total), bold: true),
        ],
      );
}

// ------------------------------------------------------------------ live map (OpenStreetMap)
class LiveMap extends StatefulWidget {
  const LiveMap({
    super.key,
    required this.store,
    this.home,
    this.rider,
    this.height = 240,
  });
  final LatLng store;
  final LatLng? home, rider;
  final double height;
  @override
  State<LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<LiveMap> {
  final _ctl = MapController();

  Marker _pin(LatLng p, IconData icon, Color c, {double size = 40}) => Marker(
        point: p,
        width: size,
        height: size,
        child: Container(
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black26)],
          ),
          child: Icon(icon, color: Colors.white, size: size * .5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pts = <LatLng>[
      widget.store,
      if (widget.home != null) widget.home!,
      if (widget.rider != null) widget.rider!,
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _ctl,
              options: MapOptions(
                initialCenter: widget.rider ?? widget.store,
                initialZoom: 13,
                initialCameraFit: pts.length > 1
                    ? CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints(pts),
                        padding: const EdgeInsets.all(50),
                      )
                    : null,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.shwapno.app',
                ),
                if (widget.home != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [widget.rider ?? widget.store, widget.home!],
                        color: kGreen,
                        strokeWidth: 4,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    _pin(widget.store, Icons.storefront, kGreenDark),
                    if (widget.home != null)
                      _pin(widget.home!, Icons.home, kBlue),
                    if (widget.rider != null)
                      _pin(
                        widget.rider!,
                        Icons.delivery_dining,
                        kRed,
                        size: 48,
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 6,
              bottom: 4,
              child: Container(
                color: Colors.white70,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: const LText(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 10),
                ),
              ),
            ),
            if (widget.rider != null)
              Positioned(
                right: 8,
                top: 8,
                child: FloatingActionButton.small(
                  heroTag: null,
                  onPressed: () => _ctl.move(widget.rider!, 15),
                  child: const Icon(Icons.my_location),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.productId});
  final String productId;
  @override
  Widget build(BuildContext context) {
    final store = SavedProducts.forUser(context.watch<Session>().uid);
    return AnimatedBuilder(
        animation: store,
        builder: (context, _) => IconButton(
            tooltip: tr(
                context,
                store.contains(productId)
                    ? 'Remove from saved'
                    : 'Save product'),
            onPressed: () => store.toggle(productId),
            iconSize: 18,
            padding: const EdgeInsets.all(6),
            icon: Icon(
                store.contains(productId)
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: store.contains(productId) ? kRed : kMuted)));
  }
}
