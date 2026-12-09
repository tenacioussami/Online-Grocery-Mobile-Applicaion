import 'package:flutter/foundation.dart';
// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/language.dart';
import '../core/catalog_photos.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../services/media.dart';

String productAsset(Product p) =>
    bundledProductPhotos[productPhotoKey(p)] ?? '';
String categoryAsset(String id) =>
    catalogPhotoAssets[const {
      'veg': 'P1003',
      'rice': 'P1022',
      'meat': 'P1010',
      'dairy': 'P1011',
      'snacks': 'P1016',
      'bev': 'P1019',
      'care': 'P1034',
      'home': 'P1037',
    }[id]] ??
    'assets/images/groceries.jpg';

class MediaPhoto extends StatelessWidget {
  const MediaPhoto({
    super.key,
    this.id = '',
    this.version = 0,
    this.url = '',
    this.asset = '',
    this.fit = BoxFit.cover,
    this.fallback,
  });
  final String id, url, asset;
  final int version;
  final BoxFit fit;
  final Widget? fallback;
  Widget _fallback() =>
      fallback ??
      const ColoredBox(
        color: kGreenLight,
        child: Center(
          child: Icon(Icons.shopping_basket_outlined, size: 40, color: kGreen),
        ),
      );
  Widget _asset() => asset.isEmpty
      ? _fallback()
      : Image.asset(
          asset,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, e, s) => _fallback(),
        );
  Widget _url() => url.isEmpty
      ? _asset()
      : Image.network(
          url,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, e, s) => _asset(),
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : _asset(),
        );
  @override
  Widget build(BuildContext context) {
    if (version <= 0 || id.isEmpty) return _url();
    return FutureBuilder<Uint8List?>(
      future: MediaService.load(id, version),
      builder: (_, snapshot) => snapshot.data == null
          ? _url()
          : Image.memory(
              snapshot.data!,
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              gaplessPlayback: true,
              errorBuilder: (_, e, s) => _url(),
            ),
    );
  }
}

class PhotoEditor extends StatefulWidget {
  const PhotoEditor({
    super.key,
    required this.label,
    required this.onChanged,
    required this.onRemove,
    required this.onBusy,
    this.data,
    this.id = '',
    this.version = 0,
    this.url = '',
    this.asset = '',
  });
  final String label, id, url, asset;
  final int version;
  final Uint8List? data;
  final ValueChanged<Uint8List> onChanged;
  final VoidCallback onRemove;
  final ValueChanged<bool> onBusy;
  @override
  State<PhotoEditor> createState() => _PhotoEditorState();
}

class _PhotoEditorState extends State<PhotoEditor> {
  bool busy = false;
  final picker = ImagePicker();
  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recover());
    }
  }

  Future<void> _recover() async {
    try {
      final lost = await picker.retrieveLostData();
      if (lost.files?.isNotEmpty == true && mounted)
        await _prepare(lost.files!.first);
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  void _error(Object error) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LText(errText(error)), backgroundColor: kRed),
      );
  Future<void> _prepare(XFile file) async {
    if (!mounted) return;
    setState(() => busy = true);
    widget.onBusy(true);
    try {
      final bytes = await MediaService.prepare(file);
      if (mounted) widget.onChanged(bytes);
    } catch (e) {
      if (mounted) _error(e);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.onBusy(false);
      }
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (busy) return;
    try {
      final file = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file != null && mounted) await _prepare(file);
    } catch (e) {
      if (mounted) _error(e);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LText(
              widget.label,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: busy
                    ? const Center(child: CircularProgressIndicator())
                    : widget.data != null
                        ? Image.memory(widget.data!, fit: BoxFit.contain)
                        : MediaPhoto(
                            id: widget.id,
                            version: widget.version,
                            url: widget.url,
                            asset: widget.asset,
                            fit: BoxFit.contain,
                          ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const LText('Gallery'),
                ),
                if (!kIsWeb)
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const LText('Camera'),
                  ),
                TextButton(
                  onPressed: busy ? null : widget.onRemove,
                  child: const LText('Remove'),
                ),
              ],
            ),
          ],
        ),
      );
}
