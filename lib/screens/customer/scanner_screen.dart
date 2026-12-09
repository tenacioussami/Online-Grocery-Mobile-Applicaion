// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language.dart';

import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart' show Product;
import '../../state/catalog.dart';
import '../../widgets/common.dart';
import 'product_screens.dart';

/// Real camera scanner (Google ML Kit via mobile_scanner).
/// [onFound] lets the admin app open the product editor instead of the product page.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.onFound});
  final Future<void> Function(BuildContext context, Product p)? onFound;
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ctl = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.code128,
      BarcodeFormat.qrCode,
    ],
  );
  final manual = TextEditingController();
  bool busy = false;
  bool torch = false;

  @override
  void dispose() {
    ctl.dispose();
    manual.dispose();
    super.dispose();
  }

  Future<void> _handle(String raw) async {
    if (busy) return;
    busy = true;
    try {
      final code = raw.trim();
      final p = context.read<Catalog>().byCode(code);
      if (p == null) {
        await showModalBottomSheet(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.search_off, color: kRed),
                      SizedBox(width: 8),
                      LText(
                        'Not in Bazar-Sodai database',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LText(
                    'Code: $code',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const LText(
                    'We only show products that exist in our database - we never guess a price. Try another product or type the Product ID.',
                    style: TextStyle(color: kMuted),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(c),
                    child: const LText('Scan again'),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        try {
          await ctl.stop();
        } catch (_) {}
        if (!mounted) return;
        if (widget.onFound != null) {
          await widget.onFound!(context, p);
        } else {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProductScreen(id: p.id)),
          );
        }
        if (!mounted) return;
        try {
          await ctl.start();
        } catch (_) {}
      }
    } finally {
      busy = false;
    }
  }

  Future<void> _fromGallery() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (x == null) return;
      final cap = await ctl.analyzeImage(x.path);
      final codes = cap?.barcodes ?? const <Barcode>[];
      final v = codes.isEmpty ? null : codes.first.rawValue;
      if (!mounted) return;
      if (v == null) {
        toast(context, 'No barcode found in that photo.', error: true);
      } else {
        await _handle(v);
      }
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: LText(
          widget.onFound == null ? 'Scan product' : 'Scan to edit product',
        ),
        actions: [
          IconButton(
            tooltip: 'Torch',
            icon: Icon(torch ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              try {
                await ctl.toggleTorch();
                setState(() => torch = !torch);
              } catch (_) {}
            },
          ),
          IconButton(
            tooltip: 'Switch camera',
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => ctl.switchCamera(),
          ),
          IconButton(
            tooltip: 'Scan from photo',
            icon: const Icon(Icons.photo_library),
            onPressed: _fromGallery,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: ctl,
                  onDetect: (BarcodeCapture cap) {
                    if (cap.barcodes.isEmpty) return;
                    final v = cap.barcodes.first.rawValue;
                    if (v != null && v.isNotEmpty) _handle(v);
                  },
                ),
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 280,
                      height: 170,
                      decoration: BoxDecoration(
                        border: Border.all(color: kYellow, width: 3),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: LText(
                    'Point the camera at a product barcode',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(blurRadius: 6)],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: manual,
                          decoration: InputDecoration(
                            hintText: tr(
                              context,
                              'Type barcode or Product ID (P1026)',
                            ),
                            prefixIcon: Icon(Icons.keyboard),
                          ),
                          onSubmitted: (v) => _handle(v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(64, 52),
                        ),
                        onPressed: () => _handle(manual.text),
                        child: const LText('Find'),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BarcodeSheetScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_2),
                    label: const LText(
                      'Test barcodes (open on the other phone)',
                    ),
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
