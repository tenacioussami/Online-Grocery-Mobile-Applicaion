import '../core/config.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../state/cart.dart';
import '../state/catalog.dart';
import 'gemini_chat.dart';

class ChatOpt {
  final String label, action;
  final String? value;
  const ChatOpt(this.label, this.action, [this.value]);
}

class ChatMsg {
  final bool user;
  final String text;
  final String? productId;
  final List<ChatOpt> opts;
  final List<String> productIds;
  final bool aiGenerated;
  ChatMsg({
    this.user = false,
    this.text = '',
    this.productId,
    this.opts = const [],
    this.productIds = const [],
    this.aiGenerated = false,
  });
}

/// Gemini conversation plus deterministic catalogue/cart quick actions.
/// Product cards always resolve current catalogue prices and stock.
class Assistant {
  Assistant(this.cat, this.cart, {GeminiChat? ai}) : ai = ai ?? GeminiChat();
  final GeminiChat ai;

  void reset() {
    barcodeMode = false;
    ai.reset();
  }

  final Catalog cat;
  final CartState cart;
  bool barcodeMode = false;

  static const mainOpts = [
    ChatOpt('Ki ki product ase?', 'cats'),
    ChatOpt('Dhamaka / offer', 'offer'),
    ChatOpt('Stock nai / kom', 'stock'),
    ChatOpt('Barcode diye khujun', 'barcode'),
    ChatOpt('Full price list', 'all'),
  ];

  static const _stop = {
    'ki',
    'ase',
    'ache',
    'dam',
    'koto',
    'er',
    'ta',
    'kemon',
    'dao',
    'den',
    'ar',
    'kon',
    'kothay',
    'pabo',
    'chai',
    'what',
    'whats',
    'is',
    'the',
    'a',
    'an',
    'of',
    'price',
    'prices',
    'how',
    'much',
    'do',
    'you',
    'have',
    'for',
    'me',
    'show',
    'please',
    'any',
    'in',
    'stock',
    'available',
    'i',
    'want',
    'need',
    'buy',
    'some',
    'there',
    'are',
    'tk',
    'taka',
    'কি',
    'আছে',
    'দাম',
    'কত',
    'এর',
    'টা',
  };

  String stockTxt(Product p) => p.stock <= 0
      ? 'Stock nai'
      : (p.stock <= 5 ? 'Matro ${p.stock} ta ase' : '${p.stock} ta ase');
  String label(Product p) =>
      '${p.fullName} ${p.unit} - ${money(cat.finalPrice(p))}';

  ChatMsg reply(String t, [List<ChatOpt> o = mainOpts]) =>
      ChatMsg(text: t, opts: o);

  Future<ChatMsg> step(String a, String? v) async {
    final ps = cat.products;
    if (ps.isEmpty)
      return reply(
        'Store e ekhono kono product nai. Admin ke demo catalogue load korte bolun.',
        const [],
      );
    if (a == 'menu') {
      return reply('Ki jante chan? Niche theke beche nin:');
    }
    if (a == 'cats') {
      return reply('Kon category dekhben?', [
        for (final c in cats)
          if (ps.any((p) => p.cat == c.id))
            ChatOpt(
              '${c.short} (${ps.where((p) => p.cat == c.id).length})',
              'cat',
              c.id,
            ),
        const ChatOpt('Shob product', 'cat', 'all'),
        const ChatOpt('Main menu', 'menu'),
      ]);
    }
    if (a == 'cat') {
      final list =
          (v == 'all' ? ps.toList() : ps.where((p) => p.cat == v).toList())
            ..sort((x, y) => y.pop.compareTo(x.pop));
      final where = v == 'all' ? 'Shob mile' : '${catOf(v ?? '').name} e';
      return reply(
        '$where ${list.length} ta product ase. Product e tap korun - price, barcode, stock dekhte:',
        [
          for (final p in list) ChatOpt(label(p), 'prod', p.id),
          const ChatOpt('Onno category', 'cats'),
          const ChatOpt('Main menu', 'menu'),
        ],
      );
    }
    if (a == 'prod') {
      final p = cat.byId(v ?? '');
      if (p == null) return reply('Ei product ar database e nai.');
      return ChatMsg(
        productId: p.id,
        opts: [
          if (p.stock > 0) ChatOpt('Add to Cart', 'add', p.id),
          ChatOpt('Ei category r onno product', 'cat', p.cat),
          const ChatOpt('Main menu', 'menu'),
        ],
      );
    }
    if (a == 'add') {
      final p = cat.byId(v ?? '');
      if (p == null) return reply('Product pawa jayni.');
      final err = await cart.add(p);
      if (err != null) return reply('Sorry: $err');
      return reply(
        '${p.fullName} cart e add hoyeche (cart e ekhon ${cart.qty(p.id)} ta).',
        const [
          ChatOpt('Cart dekhun', 'gocart'),
          ChatOpt('Aro product', 'cats'),
          ChatOpt('Main menu', 'menu'),
        ],
      );
    }
    if (a == 'offer') {
      final live = cat.liveOffers;
      final list = cat.deals;
      final head = live.isNotEmpty
          ? 'Dhamaka "${live.first.title}" cholche - ${live.first.pct}% porjonto chhar! '
          : 'Ekhon kono Dhamaka offer nai, tobe ei product gulo te discount ase: ';
      return reply('$head\n${list.length} ta product:', [
        for (final p in list)
          ChatOpt('${label(p)} (-${cat.offPct(p)}%)', 'prod', p.id),
        const ChatOpt('Main menu', 'menu'),
      ]);
    }
    if (a == 'stock') {
      final out = ps.where((p) => p.stock <= 0).toList();
      final low = ps.where((p) => p.stock > 0 && p.stock <= 5).toList();
      return reply(
        'Stock nai: ${out.isEmpty ? 'kichu na' : out.map((p) => p.fullName).join(', ')}\nKom stock (5 ba kom): ${low.isEmpty ? 'kichu na' : low.map((p) => '${p.fullName} (${p.stock})').join(', ')}',
        [
          for (final p in [...out, ...low]) ChatOpt(p.fullName, 'prod', p.id),
          const ChatOpt('Main menu', 'menu'),
        ],
      );
    }
    if (a == 'barcode') {
      barcodeMode = true;
      return reply(
        'Barcode number (13 digit) ba Product ID (jemon P1026) type kore send korun:',
        const [ChatOpt('Main menu', 'menu')],
      );
    }
    if (a == 'all') {
      return reply(
        'Full price list (ID - product - price - stock):\n${ps.map((p) => '${p.id} - ${p.fullName} ${p.unit} - ${money(cat.finalPrice(p))} - ${p.stock > 0 ? '${p.stock} ta' : 'stock nai'}').join('\n')}',
      );
    }
    return reply('Ki jante chan?');
  }

  Future<ChatMsg> typed(String q) async {
    final t = q.trim();
    if (t.isEmpty || t.length > GeminiChat.maxQuestionLength) {
      return reply('Proshno 1-1500 character er moddhe likhun.');
    }
    // Exact product IDs/barcodes keep working without a network/model request.
    final code = t.replaceAll(RegExp(r'\s'), '');
    if (cat.byCode(code) != null ||
        (barcodeMode && RegExp(r'^\d{6,14}$').hasMatch(code))) {
      return catalogueSearch(t);
    }
    barcodeMode = false;
    if (cat.products.isEmpty) {
      return reply(
        'Catalogue ekhono load hoyni. Kichukhon por abar cheshta korun.',
      );
    }
    try {
      final result = await ai.ask(t, [
        for (final p in cat.products)
          {
            'id': p.id,
            'name': p.fullName,
            'nameBn': p.nameBn,
            'category': catOf(p.cat).name,
            'unit': p.unit,
            'priceBdt': cat.finalPrice(p),
            'stock': p.stock,
          },
      ]);
      return ChatMsg(
        text: result.message,
        aiGenerated: true,
        productIds: result.productIds,
        opts: [
          for (final id in result.productIds)
            if (cat.byId(id) case final p?) ChatOpt(label(p), 'prod', id),
          const ChatOpt('Main menu', 'menu'),
        ],
      );
    } catch (e) {
      final fallback = await catalogueSearch(t);
      return ChatMsg(
        text:
            '${aiErrorMessage(e)}\n\nCatalogue search (Gemini noy):\n${fallback.text}',
        productId: fallback.productId,
        opts: fallback.opts,
      );
    }
  }

  Future<ChatMsg> catalogueSearch(String q) async {
    final t = q.trim();
    final code = t.replaceAll(RegExp(r'\s'), '');
    final byCode = cat.byCode(code);
    if (byCode != null) {
      barcodeMode = false;
      return step('prod', byCode.id);
    }
    if (barcodeMode && RegExp(r'^\d{6,14}$').hasMatch(code)) {
      barcodeMode = false;
      return reply(
        'Barcode $code er kono product amader database e nai. Ami price guess kori na - store staff ke jiggesh korun.',
      );
    }
    barcodeMode = false;
    final low = t.toLowerCase();
    if (RegExp(
      r'(ki ki|kon kon|what|which).*(product|jinis|item)|product list|কি কি|সব পণ্য',
    ).hasMatch(low))
      return step('cats', null);
    if (RegExp(
      r'stock nai|out of stock|low stock|stock kom|স্টক নাই',
    ).hasMatch(low))
      return step('stock', null);
    if (RegExp(r'dhamaka|offer|discount|chhar|ছাড়|অফার').hasMatch(low) &&
        !RegExp(r'\d').hasMatch(low))
      return step('offer', null);
    if (RegExp(r'^(hi|hello|salam|assalamu|hey)\b').hasMatch(low))
      return reply(
        'Walaikum assalam! Ami apnake product, price, stock ar offer khujte help korte pari.',
      );

    final words = low
        .split(RegExp(r'[^a-z0-9ঀ-৿]+'))
        .where((w) => w.length >= 2 && !_stop.contains(w))
        .toList();
    final scored = <Product, int>{};
    for (final p in cat.products) {
      final txt = p.searchText;
      var s = 0;
      for (final w in words) {
        if (txt.contains(w)) s += 2;
        if (catOf(p.cat).name.toLowerCase().startsWith(w)) s += 1;
      }
      if (s > 0) scored[p] = s;
    }
    final found = scored.keys.toList()
      ..sort((a, b) => scored[b]!.compareTo(scored[a]!));
    if (found.isEmpty) {
      return reply(
        'Sorry, "$t" amader database e pai ni. Ami shudhu Bazar-Sodai r live product data theke uttor dei. Option theke beche nin:',
      );
    }
    final top = found.take(6).toList();
    final lines = top
        .map((p) {
          final f = cat.finalPrice(p);
          final was = f < p.price ? ' (was ${money(p.price)})' : '';
          return '- ${p.fullName} ${p.unit}: ${money(f)}$was - ${stockTxt(p)}';
        })
        .join('\n');
    return reply('Ei product gulo pawa geche:\n$lines', [
      for (final p in top) ChatOpt(label(p), 'prod', p.id),
      const ChatOpt('Main menu', 'menu'),
    ]);
  }
}
