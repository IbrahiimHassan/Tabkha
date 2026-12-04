import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../card_input.dart';

class PaymentCardPreview extends StatelessWidget {
  const PaymentCardPreview({
    super.key,
    required this.number,
    required this.holder,
    required this.expiry,
    required this.cvvLength,
    required this.showBack,
  });

  final String number;
  final String holder;
  final String expiry;
  final int cvvLength;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final digits = cardDigits(number);
    final suffix = digits.length < 4
        ? '••••'
        : digits.substring(digits.length - 4);
    return ExcludeSemantics(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: showBack ? 1 : 0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          builder: (context, value, _) {
            final back = value >= 0.5;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(math.pi * value),
              child: AspectRatio(
                aspectRatio: 1.65,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0B6345),
                        Color(0xFF1D6A4B),
                        Color(0xFF284B2A),
                      ],
                    ),
                    border: Border.all(color: const Color(0xFF07583C)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x25005235),
                        blurRadius: 18,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(back ? math.pi : 0),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: 360,
                        height: 218,
                        child: back
                            ? Column(
                                key: const Key('payment-card-back'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Spacer(),
                                  Container(
                                    height: 36,
                                    color: const Color(0xFF16291F),
                                  ),
                                  const SizedBox(height: 16),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE7EDE4),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          children: [
                                            const Text(
                                              'CVV',
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10,
                                              ),
                                            ),
                                            Text(
                                              List.filled(
                                                cvvLength.clamp(0, 4),
                                                '•',
                                              ).join().padRight(3, '•'),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 21,
                                                letterSpacing: 4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  const Padding(
                                    padding: EdgeInsets.fromLTRB(24, 0, 24, 18),
                                    child: Text(
                                      'Tabkha  طبخة',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Padding(
                                key: const Key('payment-card-front'),
                                padding: const EdgeInsets.all(22),
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.ramen_dining,
                                            color: Color(0xFFF4D381),
                                            size: 25,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Tabkha',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'طبخة',
                                            style: TextStyle(
                                              color: Color(0xFFE7D193),
                                              fontSize: 12,
                                            ),
                                          ),
                                          Spacer(),
                                          Icon(
                                            Icons.contactless_outlined,
                                            color: Colors.white70,
                                            size: 27,
                                          ),
                                        ],
                                      ),
                                      const Spacer(),
                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Icon(
                                          Icons.sim_card_rounded,
                                          size: 35,
                                          color: Color(0xFFEABD52),
                                        ),
                                      ),
                                      const Spacer(),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          '••••  ••••  ••••  $suffix',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 24,
                                            letterSpacing: 2.4,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  l.cardHolder.toUpperCase(),
                                                  style: const TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 10,
                                                    letterSpacing: 1,
                                                  ),
                                                ),
                                                Text(
                                                  holder.trim().isEmpty
                                                      ? l.cardHolderPlaceholder
                                                      : holder
                                                            .trim()
                                                            .toUpperCase(),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                l.cardExpires.toUpperCase(),
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 10,
                                                  letterSpacing: 1,
                                                ),
                                              ),
                                              Text(
                                                expiry.isEmpty
                                                    ? 'MM/YY'
                                                    : expiry,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
