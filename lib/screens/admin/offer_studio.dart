import 'dart:typed_data';

// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/language.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../state/catalog.dart';
import '../../widgets/common.dart';
import '../../widgets/media_widgets.dart';
import '../../widgets/offer_banner.dart';

class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Logo(size: 18), SizedBox(width: 8), Pill('ADMIN')])),
        actions: const [LanguageSwitch()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OfferFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const LText('New offer'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          const LText('Offer studio',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const LText(
            'Create offers your customers will see',
            style: TextStyle(color: kMuted),
          ),
          const SizedBox(height: 16),
          if (catalog.offers.isEmpty)
            const EmptyState(
              icon: Icons.local_offer_outlined,
              title: 'No offers yet',
              subtitle: 'Create your first offer',
            ),
          for (final offer in catalog.offers)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Box(
                border: offer.isLive ? kGreen : kBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: LText(
                            offerTitle(context, offer),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        Pill(
                          tr(context, offer.stateLabel),
                          color: offer.isLive ? kGreen : kAmber,
                          bg: offer.isLive ? kGreenLight : kAmberLight,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LText(
                      '${offerOccasion(context, offer)} · ${language(context).digits(offer.pct)}%',
                    ),
                    LText(
                      offerScope(context, offer),
                      style: const TextStyle(color: kMuted),
                    ),
                    LText(
                      '${fDateTime(offer.start)} → ${fDateTime(offer.end)}',
                      style: const TextStyle(color: kMuted, fontSize: 12),
                    ),
                    LText(
                      '${language(context).digits(catalog.products.where(offer.covers).length)} ${tr(context, 'products covered')}',
                      style: const TextStyle(color: kMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    LText(
                      offer.showOnHome
                          ? 'Customers see this offer on Home.'
                          : 'Hidden from Home; discount still applies.',
                      style: const TextStyle(fontSize: 12, color: kGreen),
                    ),
                    Row(
                      children: [
                        if (offer.isLive)
                          Countdown(
                            offer.end,
                            style: const TextStyle(
                              color: kRed,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OfferFormScreen(offer: offer),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const LText('Edit'),
                        ),
                        if (offer.active && offer.end.isAfter(DateTime.now()))
                          TextButton(
                            onPressed: () async {
                              if (!await confirmDialog(
                                context,
                                tr(context, 'End offer now?'),
                                offerTitle(context, offer),
                                ok: tr(context, 'End now'),
                                danger: true,
                              )) return;
                              try {
                                await Repo.endOffer(offer);
                              } catch (e) {
                                if (context.mounted)
                                  toast(context, errText(e), error: true);
                              }
                            },
                            child: const LText(
                              'End offer',
                              style: TextStyle(color: kRed),
                            ),
                          ),
                      ],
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

class OfferFormScreen extends StatefulWidget {
  const OfferFormScreen({super.key, this.offer});
  final Offer? offer;
  @override
  State<OfferFormScreen> createState() => _OfferFormScreenState();
}

class _OfferFormScreenState extends State<OfferFormScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title,
      titleBn,
      pct,
      customOccasion,
      occasionBn,
      bannerUrl;
  final search = TextEditingController();
  final selectedCats = <String>{}, selectedProducts = <String>{};
  static const occasions = [
    'Year End',
    'Eid',
    'Ramadan',
    'Pohela Boishakh',
    'Weekend',
    'Anniversary',
    'Winter Sale',
    'Other',
  ];
  String scope = 'all', occasion = 'Year End';
  late DateTime start, end;
  bool startNow = true,
      showOnHome = true,
      notifyCustomers = true,
      active = true;
  bool removedBanner = false, photoBusy = false;
  Uint8List? banner;
  @override
  void initState() {
    super.initState();
    final offer = widget.offer;
    title = TextEditingController(text: offer?.title ?? 'Year End Offer');
    titleBn = TextEditingController(text: offer?.titleBn ?? 'বছর শেষের অফার');
    pct = TextEditingController(text: '${offer?.pct ?? 20}');
    bannerUrl = TextEditingController(text: offer?.bannerUrl ?? '');
    occasion = offer == null
        ? 'Year End'
        : occasions.contains(offer.occasion)
            ? offer.occasion
            : 'Other';
    customOccasion = TextEditingController(
      text: occasion == 'Other' ? offer?.occasion ?? '' : '',
    );
    occasionBn = TextEditingController(text: offer?.occasionBn ?? 'বছর শেষ');
    start = offer?.start ?? DateTime.now();
    end = offer?.end ?? DateTime.now().add(const Duration(days: 1));
    startNow = offer == null;
    scope = offer?.scope ?? 'all';
    selectedCats.addAll(offer?.cats ?? []);
    selectedProducts.addAll(offer?.pids ?? []);
    showOnHome = offer?.showOnHome ?? true;
    notifyCustomers =
        offer == null; // Editing does not send another alert unless requested.
    active = offer?.active ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      title,
      titleBn,
      pct,
      customOccasion,
      occasionBn,
      bannerUrl,
      search,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final current = isStart ? start : end;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    setState(() {
      final result = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (isStart) {
        start = result;
        startNow = false;
      } else {
        end = result;
      }
    });
  }

  Offer _value() => Offer(
        id: widget.offer?.id ?? '',
        title: title.text.trim(),
        titleBn: titleBn.text.trim(),
        occasion: occasion == 'Other' ? customOccasion.text.trim() : occasion,
        occasionBn: occasionBn.text.trim(),
        scope: scope,
        pct: int.tryParse(pct.text) ?? 0,
        cats: selectedCats.toList(),
        pids: selectedProducts.toList(),
        start: startNow ? DateTime.now() : start,
        end: end,
        active: active,
        showOnHome: showOnHome,
        notifyCustomers: notifyCustomers,
        bannerUrl: bannerUrl.text.trim(),
        bannerVersion: banner != null
            ? DateTime.now().microsecondsSinceEpoch
            : removedBanner
                ? 0
                : widget.offer?.bannerVersion ?? 0,
      );
  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    await Repo.saveOffer(_value(), banner: banner, removeBanner: removedBanner);
    if (mounted) {
      toast(context, tr(context, 'Offer saved.'));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    final products = catalog.search(search.text);
    final preview = _value();
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Logo(size: 18), SizedBox(width: 8), Pill('ADMIN')])),
        actions: const [LanguageSwitch()],
      ),
      bottomNavigationBar: SafeArea(
          child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: kBorder))),
              child: Row(children: [
                Expanded(
                    child: BusyButton(
                        label: widget.offer == null
                            ? 'Publish offer'
                            : 'Save changes',
                        icon: Icons.check_circle_outline,
                        onPressed: photoBusy ? null : _save)),
                if (widget.offer != null && widget.offer!.active) ...[
                  const SizedBox(width: 8),
                  BusyButton(
                      label: 'End offer',
                      outlined: true,
                      expand: false,
                      color: kRed,
                      onPressed: () async {
                        if (!await confirmDialog(
                            context,
                            tr(context, 'End offer now?'),
                            offerTitle(context, widget.offer!),
                            ok: tr(context, 'End now'),
                            danger: true)) return;
                        await Repo.endOffer(widget.offer!);
                        if (mounted) Navigator.pop(context);
                      })
                ],
              ]))),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const LText('Offer studio',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
            const LText('Create offers your customers will see',
                style: TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 14),
            if (widget.offer != null)
              Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Box(
                      color: widget.offer!.isLive ? kGreenLight : kAmberLight,
                      child: Row(children: [
                        Icon(
                            widget.offer!.isLive
                                ? Icons.check_circle
                                : Icons.schedule,
                            color: kGreen),
                        const SizedBox(width: 8),
                        Expanded(
                            child: LText(offerTitle(context, widget.offer!),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800))),
                        Pill(tr(context, widget.offer!.stateLabel))
                      ]))),
            TextFormField(
              controller: title,
              decoration: InputDecoration(
                labelText: tr(context, 'Offer name · English'),
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) => (v ?? '').trim().length < 3
                  ? tr(context, 'Enter an offer title.')
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: titleBn,
              decoration: InputDecoration(
                labelText: tr(context, 'অফারের নাম · বাংলা (ঐচ্ছিক)'),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            PickerField(
              label: tr(context, 'Occasion'),
              value: tr(context, occasion),
              options: occasions.map((e) => tr(context, e)).toList(),
              onChanged: (value) => setState(() {
                occasion = occasions.firstWhere((e) => tr(context, e) == value);
                occasionBn.text = banglaStrings[occasion] ?? '';
              }),
            ),
            if (occasion == 'Other') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: customOccasion,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr(context, 'Custom occasion · English'),
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? tr(context, 'Enter the occasion.')
                    : null,
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: occasionBn,
              decoration: InputDecoration(
                labelText: tr(context, 'উপলক্ষ · বাংলা (ঐচ্ছিক)'),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: pct,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr(context, 'Discount %'),
                suffixText: '%',
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final n = int.tryParse(v ?? '') ?? 0;
                return n < 1 || n > 90
                    ? tr(context, 'Discount must be 1-90%.')
                    : null;
              },
            ),
            const SectionHeader('Applies to'),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final item in [
                  ('all', 'All products'),
                  ('cat', 'Categories'),
                  ('pick', 'Selected products'),
                ])
                  ChoiceChip(
                    label: LText(item.$2),
                    selected: scope == item.$1,
                    onSelected: (_) => setState(() => scope = item.$1),
                  ),
              ],
            ),
            if (scope == 'cat') ...[
              const SizedBox(height: 12),
              const LText('Pick one or more categories.'),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final category in cats)
                    FilterChip(
                      label: LText(categoryName(context, category.id)),
                      selected: selectedCats.contains(category.id),
                      onSelected: (selected) => setState(
                        () => selected
                            ? selectedCats.add(category.id)
                            : selectedCats.remove(category.id),
                      ),
                    ),
                ],
              ),
            ],
            if (scope == 'pick') ...[
              const SizedBox(height: 12),
              const LText('Pick one or more products.'),
              LText(
                '${language(context).digits(selectedProducts.length)} ${tr(context, 'selected products')}',
              ),
              const SizedBox(height: 8),
              TextField(
                controller: search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: tr(context, 'Search products'),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 260,
                child: products.isEmpty
                    ? const Center(child: LText('Nothing found'))
                    : ListView.builder(
                        itemCount: products.length,
                        itemBuilder: (context, i) {
                          final product = products[i];
                          return CheckboxListTile(
                            value: selectedProducts.contains(product.id),
                            secondary: SizedBox(
                              width: 42,
                              height: 42,
                              child: ProductThumb(product, size: 42),
                            ),
                            title: LText(
                              productName(context, product),
                              maxLines: 2,
                            ),
                            subtitle: LText(
                              '${product.id} · ${money(product.price)}',
                            ),
                            onChanged: (value) => setState(
                              () => value == true
                                  ? selectedProducts.add(product.id)
                                  : selectedProducts.remove(product.id),
                            ),
                          );
                        },
                      ),
              ),
              if (selectedProducts.isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: [
                    for (final id in selectedProducts)
                      InputChip(
                        label: LText(
                          catalog.byId(id) == null
                              ? id
                              : productName(context, catalog.byId(id)!),
                        ),
                        onDeleted: () =>
                            setState(() => selectedProducts.remove(id)),
                      ),
                  ],
                ),
            ],
            const SectionHeader('Choose date & time'),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const LText('Start now'),
              value: startNow,
              onChanged: (value) => setState(() {
                startNow = value;
                if (value) start = DateTime.now();
              }),
            ),
            if (!startNow)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event, color: kGreen),
                title: const LText('Starts'),
                subtitle: LText(fDateTime(start)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () => _pickDate(true),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available, color: kGreen),
              title: const LText('Ends'),
              subtitle: LText(fDateTime(end)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
            PhotoEditor(
              label: 'Campaign banner',
              data: banner,
              id: 'offer_${widget.offer?.id ?? ''}',
              version: removedBanner ? 0 : widget.offer?.bannerVersion ?? 0,
              url: bannerUrl.text,
              asset: 'assets/images/groceries.jpg',
              onBusy: (v) => setState(() => photoBusy = v),
              onChanged: (bytes) => setState(() {
                banner = bytes;
                removedBanner = false;
                bannerUrl.clear();
              }),
              onRemove: () => setState(() {
                banner = null;
                removedBanner = true;
                bannerUrl.clear();
              }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: bannerUrl,
              decoration: InputDecoration(
                labelText: tr(context, 'Image URL (optional)'),
              ),
              onChanged: (_) => setState(() {
                banner = null;
                removedBanner = true;
              }),
              validator: (value) => (value ?? '').trim().isEmpty ||
                      (Uri.tryParse(value!.trim())?.scheme == 'https' &&
                          (Uri.tryParse(value.trim())?.host.isNotEmpty ??
                              false))
                  ? null
                  : tr(context, 'Paste an HTTPS image link'),
            ),
            const SectionHeader('Customer visibility'),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const LText('Enable offer'),
              value: active,
              onChanged: (v) => setState(() => active = v),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const LText('Show on home'),
              value: showOnHome,
              onChanged: (v) => setState(() => showOnHome = v),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const LText('Notify customers'),
              value: notifyCustomers,
              onChanged: (v) => setState(() => notifyCustomers = v),
            ),
            const SectionHeader('Customer preview'),
            OfferBanner(
              offer: preview,
              previewData: banner == null
                  ? null
                  : Image.memory(banner!, fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
            const Note('The best eligible price applies. Offers do not stack.'),
            const SizedBox(height: 16),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
