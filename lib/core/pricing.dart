import '../models/models.dart';

/// Shared by cards, cart and checkout. Promotions never stack.
Offer? bestOffer(Product product, Iterable<Offer> offers, {DateTime? at}) {
  final now = at ?? DateTime.now();
  Offer? best;
  for (final offer in offers) {
    if (offer.pct < 1 || offer.pct > 90) continue;
    if (offer.isLiveAt(now) &&
        offer.covers(product) &&
        (best == null || offer.pct > best.pct)) best = offer;
  }
  return best;
}

int effectivePrice(Product product, Iterable<Offer> offers, {DateTime? at}) {
  var price = product.price;
  if (product.disc != null && product.disc! > 0 && product.disc! < price) {
    price = product.disc!;
  }
  final offer = bestOffer(product, offers, at: at);
  if (offer != null) {
    final candidate = (product.price * (100 - offer.pct) / 100).round();
    if (candidate < price) price = candidate;
  }
  return price;
}

String? validateOffer(Offer offer) {
  if (offer.title.trim().length < 3) return 'Enter an offer title.';
  if (offer.occasion.trim().isEmpty) return 'Enter the occasion.';
  if (offer.pct < 1 || offer.pct > 90) return 'Discount must be 1-90%.';
  if (!offer.end.isAfter(offer.start))
    return 'End time must be after start time.';
  if (!offer.end.isAfter(DateTime.now())) return 'Choose a future end time.';
  if (!['all', 'cat', 'pick'].contains(offer.scope))
    return 'Choose an offer scope.';
  if (offer.scope == 'cat' && offer.cats.isEmpty)
    return 'Select at least one category.';
  if (offer.scope == 'pick' && offer.pids.isEmpty)
    return 'Select at least one product.';
  return null;
}
