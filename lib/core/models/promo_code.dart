import 'codec.dart';

/// `promoCodes` collection (owner: Islam). Doc id == code.
class PromoCode {
  final String code;
  final int percent;
  final int maxUses;
  final int usedCount;
  final bool active;

  const PromoCode({
    required this.code,
    required this.percent,
    required this.maxUses,
    this.usedCount = 0,
    this.active = true,
  });

  PromoCode copyWith({int? percent, int? maxUses, int? usedCount, bool? active}) => PromoCode(
        code: code,
        percent: percent ?? this.percent,
        maxUses: maxUses ?? this.maxUses,
        usedCount: usedCount ?? this.usedCount,
        active: active ?? this.active,
      );

  Map<String, dynamic> toMap() =>
      {'code': code, 'percent': percent, 'maxUses': maxUses, 'usedCount': usedCount, 'active': active};

  factory PromoCode.fromMap(Map<String, dynamic> m) => PromoCode(
        code: m['code'] as String,
        percent: readInt(m['percent']),
        maxUses: readInt(m['maxUses']),
        usedCount: readInt(m['usedCount']),
        active: (m['active'] ?? true) as bool,
      );
}
