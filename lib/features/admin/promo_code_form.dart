import '../../core/models/models.dart';

/// Promo code rules shared by the admin form, firestore.rules and Islam's
/// checkout function (percent 1..100, usedCount < maxUses).
const kPromoCodeMinLength = 3;
const kPromoCodeMaxLength = 20;
const kPromoMaxUses = 100000;
final _codePattern = RegExp(
  '^[A-Z0-9]{$kPromoCodeMinLength,$kPromoCodeMaxLength}\$',
);

/// A create was refused because the code already exists.
class PromoCodeExistsException implements Exception {
  const PromoCodeExistsException(this.code);
  final String code;
  @override
  String toString() => 'Promo code $code already exists';
}

/// Codes are stored uppercase; that is also the document id.
String normalizePromoCode(String raw) => raw.trim().toUpperCase();

/// Error keys, turned into text by the screen.
enum PromoFieldError {
  codeRequired,
  codeFormat,
  codeTaken,
  percent,
  maxUses,
  belowUsed,
}

PromoFieldError? validatePromoCode(String raw) {
  final code = normalizePromoCode(raw);
  if (code.isEmpty) return PromoFieldError.codeRequired;
  if (!_codePattern.hasMatch(code)) return PromoFieldError.codeFormat;
  return null;
}

int? _wholeNumber(String raw) {
  final t = raw.trim();
  if (!RegExp(r'^\d+$').hasMatch(t)) return null;
  return int.tryParse(t);
}

PromoFieldError? validatePercent(String raw) {
  final n = _wholeNumber(raw);
  return n == null || n < 1 || n > 100 ? PromoFieldError.percent : null;
}

/// When editing, [usedCount] is the current redemptions: maxUses can't go
/// below it.
PromoFieldError? validateMaxUses(String raw, {int usedCount = 0}) {
  final n = _wholeNumber(raw);
  if (n == null || n < 1 || n > kPromoMaxUses) return PromoFieldError.maxUses;
  if (n < usedCount) return PromoFieldError.belowUsed;
  return null;
}

int parsePromoNumber(String raw) => int.parse(raw.trim());

bool isExhausted(PromoCode p) => p.usedCount >= p.maxUses;

/// Active and still redeemable at checkout.
bool isLive(PromoCode p) => p.active && !isExhausted(p);

/// 0..100, for the progress bar label.
int redeemedPercent(PromoCode p) => p.maxUses <= 0
    ? 100
    : (p.usedCount * 100 / p.maxUses).clamp(0, 100).floor();

class PromoSummary {
  const PromoSummary({
    required this.live,
    required this.total,
    required this.redeemed,
  });
  final int live;
  final int total;
  final int redeemed;

  factory PromoSummary.of(Iterable<PromoCode> codes) => PromoSummary(
    live: codes.where(isLive).length,
    total: codes.length,
    redeemed: codes.fold(0, (sum, p) => sum + p.usedCount),
  );
}
