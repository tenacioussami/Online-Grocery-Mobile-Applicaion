// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../models/models.dart';
import '../../services/repo.dart';
import '../../widgets/common.dart';

export 'offer_studio.dart';

class PromoScreen extends StatefulWidget {
  const PromoScreen({super.key});
  @override
  State<PromoScreen> createState() => _PromoScreenState();
}

class _PromoScreenState extends State<PromoScreen> {
  final title = TextEditingController(), body = TextEditingController();
  static const templates = [
    (
      'Free delivery weekend',
      'Free home delivery on orders over ৳1000 this weekend. Shop now!',
    ),
    (
      'Fresh fish arrived',
      'Fresh rui and hilsa just arrived at all Bazar-Sodai branches.',
    ),
    (
      'Double points day',
      'Shop today and enjoy your loyalty points. Every ৳100 = 1 point!',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const LText('Promotional message')),
        body: StreamBuilder(
          stream: Repo.notes.where('to', isEqualTo: 'all').snapshots(),
          builder: (context, snap) {
            final sent = (snap.data?.docs ?? [])
                .map((d) => AppNote.fromMap(d.id, d.data()))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Note(
                  'Sends an instant notification to every customer phone (they see a pop-up banner if the app is open).',
                  icon: Icons.campaign,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in templates)
                      ActionChip(
                        label: LText(t.$1),
                        onPressed: () => setState(() {
                          title.text = t.$1;
                          body.text = t.$2;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  decoration: InputDecoration(labelText: tr(context, 'Title')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: body,
                  maxLines: 3,
                  decoration:
                      InputDecoration(labelText: tr(context, 'Message')),
                ),
                const SizedBox(height: 16),
                BusyButton(
                  icon: Icons.send,
                  label: 'Send to all customers',
                  onPressed: () async {
                    if (title.text.trim().length < 3 ||
                        body.text.trim().length < 5)
                      throw AppException('Write a title and a message.');
                    await Repo.notify(
                      'all',
                      title.text.trim(),
                      body.text.trim(),
                      type: 'promo',
                    );
                    title.clear();
                    body.clear();
                    if (context.mounted) toast(context, 'Promotion sent!');
                  },
                ),
                const SectionHeader('Sent to all customers'),
                if (sent.isEmpty)
                  const LText('Nothing sent yet.',
                      style: TextStyle(color: kMuted)),
                for (final n in sent.take(20))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Box(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LText(
                            language(context).isBangla && n.titleBn.isNotEmpty
                                ? n.titleBn
                                : n.title,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          LText(
                            language(context).isBangla && n.bodyBn.isNotEmpty
                                ? n.bodyBn
                                : n.body,
                          ),
                          LText(
                            ago(n.createdAt),
                            style: const TextStyle(color: kMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
