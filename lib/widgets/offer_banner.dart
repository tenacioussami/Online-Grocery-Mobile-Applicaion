// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/language.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'common.dart';
import 'media_widgets.dart';

class OfferBanner extends StatelessWidget {
  const OfferBanner(
      {super.key, required this.offer, this.onTap, this.previewData});
  final Offer offer;
  final VoidCallback? onTap;
  final Widget? previewData;
  @override
  Widget build(BuildContext context) {
    final height = 180.0 +
        (MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0) - 1) * 65;
    return Material(
        color: const Color(0xFFF65535),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap,
            child: SizedBox(
                height: height,
                child: LayoutBuilder(
                    builder: (context, constraints) => Stack(children: [
                          const Positioned.fill(
                              child: DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          colors: [
                                Color(0xFFEE432B),
                                Color(0xFFFF8252)
                              ],
                                          begin: Alignment.bottomLeft,
                                          end: Alignment.topRight)))),
                          Positioned(
                              right: -32,
                              top: 0,
                              bottom: 23,
                              width: constraints.maxWidth * .56,
                              child: previewData ??
                                  MediaPhoto(
                                      id: 'offer_${offer.id}',
                                      version: offer.bannerVersion,
                                      url: offer.bannerUrl,
                                      asset: 'assets/images/offer_basket.png',
                                      fit: BoxFit.contain)),
                          Positioned.fill(
                              child: DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [
                            const Color(0xFFF04A2D),
                            const Color(0xFFF65535).withValues(alpha: .94),
                            Colors.transparent
                          ], stops: const [
                            0,
                            .42,
                            .72
                          ])))),
                          Positioned(
                              left: 15,
                              top: 12,
                              right: 8,
                              bottom: 28,
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                        constraints: BoxConstraints(
                                            maxWidth:
                                                constraints.maxWidth * .73),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                            color: kYellow,
                                            borderRadius:
                                                BorderRadius.circular(16)),
                                        child: LText(
                                            offerOccasion(context, offer)
                                                .toUpperCase(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 9.5,
                                                height: 1.2,
                                                color: kText,
                                                fontWeight: FontWeight.w900))),
                                    LText(
                                        language(context).isBangla
                                            ? '${language(context).digits(offer.pct)}% ছাড়'
                                            : 'Save ${offer.pct}%',
                                        style: const TextStyle(
                                            fontSize: 31,
                                            height: 1.1,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900)),
                                    ConstrainedBox(
                                        constraints: BoxConstraints(
                                            maxWidth:
                                                constraints.maxWidth * .65),
                                        child: LText(offerScope(context, offer),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 11.5,
                                                height: 1.2,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600))),
                                    if (onTap != null)
                                      FilledButton(
                                          onPressed: onTap,
                                          style: FilledButton.styleFrom(
                                              minimumSize: const Size(0, 28),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12),
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              shape: const StadiumBorder()),
                                          child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                LText('Shop offers',
                                                    style: TextStyle(
                                                        fontSize: 10.5)),
                                                SizedBox(width: 7),
                                                Icon(Icons.arrow_forward,
                                                    size: 14)
                                              ]))
                                    else
                                      ConstrainedBox(
                                          constraints: BoxConstraints(
                                              maxWidth:
                                                  constraints.maxWidth * .65),
                                          child: LText(
                                              offerTitle(context, offer),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.white,
                                                  fontWeight:
                                                      FontWeight.w700))),
                                  ])),
                          Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 26,
                              child: ColoredBox(
                                  color: const Color(0xFFDF4127)
                                      .withValues(alpha: .8),
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                      child: Row(children: [
                                        const Icon(Icons.schedule,
                                            size: 14, color: Colors.white),
                                        const SizedBox(width: 6),
                                        LText(
                                            offer.isUpcoming
                                                ? 'Starts'
                                                : 'Ends in',
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.white)),
                                        const SizedBox(width: 8),
                                        Countdown(
                                            offer.isUpcoming
                                                ? offer.start
                                                : offer.end,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800)),
                                      ])))),
                        ])))));
  }
}
