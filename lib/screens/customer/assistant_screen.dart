// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language.dart';

import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/assistant.dart';
import '../../services/gemini_chat.dart';
import '../../state/cart.dart';
import '../../state/catalog.dart';
import '../../state/session.dart';
import '../../widgets/common.dart';
import 'checkout_screens.dart';
import 'product_screens.dart';

void openAssistant(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const AssistantScreen()),
);

/// Gemini chat with live catalogue cards and explicit cart actions.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.ai});
  final GeminiChat? ai;
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final msgs = <ChatMsg>[];
  final input = TextEditingController();
  final scroll = ScrollController();
  late final Assistant bot;

  @override
  void initState() {
    super.initState();
    bot = Assistant(
      context.read<Catalog>(),
      context.read<CartState>(),
      ai: widget.ai,
    );
  }

  @override
  void dispose() {
    bot.reset();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  bool typing = false;

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients)
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
  });

  Future<void> _ask(String userText, Future<ChatMsg> Function() answer) async {
    if (typing) return;
    setState(() {
      msgs.add(ChatMsg(user: true, text: userText));
      typing = true;
    });
    _toEnd();
    ChatMsg r;
    try {
      r = await answer();
    } catch (e) {
      r = ChatMsg(text: 'Sorry, ${errText(e)}', opts: Assistant.mainOpts);
    }
    if (!mounted) return;
    setState(() {
      msgs.add(r);
      typing = false;
    });
    _toEnd();
  }

  void _tapOpt(ChatOpt o) {
    if (o.action == 'gocart') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CartScreen()),
      );
      return;
    }
    _ask(o.label, () => bot.step(o.action, o.value));
  }

  void _send() {
    final q = input.text.trim();
    if (q.isEmpty || typing) return;
    input.clear();
    _ask(q, () => bot.typed(q));
  }

  Widget _chips(List<ChatOpt> opts, bool active) => Opacity(
    opacity: active ? 1 : .5,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in opts)
            ActionChip(
              label: LText(
                o.label,
                style: const TextStyle(
                  color: kGreenDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFBFE0CB)),
              onPressed: active && !typing ? () => _tapOpt(o) : null,
            ),
        ],
      ),
    ),
  );

  Widget _bubble(ChatMsg m) {
    final cat = context.watch<Catalog>();
    final p = m.productId == null ? null : cat.byId(m.productId!);
    final child = p != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProductThumb(p, size: 56),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LText(
                          p.fullName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        LText(
                          '${p.unit} · ${catOf(p.cat).short}',
                          style: const TextStyle(color: kMuted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              InfoRow('Product ID', p.id, bold: true),
              InfoRow('Barcode', p.barcode),
              InfoRow(
                'Price',
                cat.finalPrice(p) < p.price
                    ? '${money(cat.finalPrice(p))} (was ${money(p.price)})'
                    : money(p.price),
                color: cat.finalPrice(p) < p.price ? kRed : null,
              ),
              if (cat.offerFor(p) != null)
                InfoRow('Offer', cat.offerFor(p)!.title, color: kRed),
              InfoRow(
                'Stock',
                bot.stockTxt(p),
                color: p.stock <= 0 ? kRed : (p.stock <= 5 ? kAmber : kGreen),
              ),
              const SizedBox(height: 6),
              Center(child: BarcodeView(p.barcode, width: 200, height: 60)),
              TextButton(
                onPressed: () => openProduct(context, p.id),
                child: const LText('Open product page'),
              ),
            ],
          )
        : LText(
            m.text,
            style: TextStyle(color: m.user ? Colors.white : kText, height: 1.4),
          );
    return Align(
      alignment: m.user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * (p != null ? .88 : .8),
        ),
        decoration: BoxDecoration(
          color: m.user ? kGreen : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: m.user ? null : Border.all(color: kBorder),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<Session>().user?.firstName ?? '';
    final last = msgs.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: kGreen,
              child: Icon(Icons.auto_awesome, color: Colors.white, size: 18),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LText(
                    'Bazar-Sodai AI Assistant',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  LText(
                    'Gemini · English / Banglish / বাংলা',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: kMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Start over',
            icon: const Icon(Icons.refresh),
            onPressed: typing
                ? null
                : () => setState(() {
                    bot.reset();
                    msgs.clear();
                  }),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.all(14),
              children: [
                _bubble(
                  ChatMsg(
                    text:
                        'Assalamu alaikum $name! Gemini ke shopping ba meal idea niye proshno korun (jemon "Khichuri ranna korte ki ki lagbe?").\nProduct ID/barcode ar niche quick option-o kaj kore.\nAI uttore bhul hote pare. Dam, stock o total product card/cart e check korun. Personal info ba password chat e deben na.',
                  ),
                ),
                if (msgs.isEmpty) _chips(Assistant.mainOpts, true),
                for (var i = 0; i < msgs.length; i++) ...[
                  if (msgs[i].aiGenerated)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Gemini AI',
                        style: TextStyle(color: kMuted, fontSize: 12),
                      ),
                    ),
                  _bubble(msgs[i]),
                  for (final id in msgs[i].productIds)
                    _bubble(ChatMsg(productId: id)),
                  if (!msgs[i].user && msgs[i].opts.isNotEmpty)
                    _chips(msgs[i].opts, i == last),
                ],
                if (typing)
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: LText(
                        'Uttor toiri hocche...',
                        style: TextStyle(color: kMuted),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      maxLength: GeminiChat.maxQuestionLength,
                      enabled: !typing,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: bot.barcodeMode
                            ? 'Barcode ba Product ID likhun...'
                            : 'Type korun... (English / বাংলা)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: typing ? null : _send,
                    icon: const Icon(Icons.send),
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
