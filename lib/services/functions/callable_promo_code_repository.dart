import 'package:cloud_functions/cloud_functions.dart';

import '../../core/models/models.dart';
import '../../core/promo_codes/promo_code_repository.dart';

/// What a customer's cart uses to check a promo code. Customers cannot read the
/// promoCodes collection, so the `checkPromoCode` Cloud Function answers
/// "valid? how many percent?" instead. The checkout still re-checks the code on
/// the server when the order is placed.
class CallablePromoCodeRepository implements PromoCodeRepository {
  CallablePromoCodeRepository({
    Future<Map<String, dynamic>> Function(String code)? call,
  }) : _call = call ?? _callFunction;

  final Future<Map<String, dynamic>> Function(String code) _call;

  static Future<Map<String, dynamic>> _callFunction(String code) async {
    final fn = FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('checkPromoCode');
    final r = await fn.call<Object?>({'code': code});
    return Map<String, dynamic>.from(r.data as Map);
  }

  /// A valid code, or null when there is no such usable code. Throws when the
  /// check itself could not be made (offline, signed out).
  @override
  Future<PromoCode?> get(String code) async {
    final r = await _call(code.trim().toUpperCase());
    if (r['valid'] != true) return null;
    return PromoCode(
      code: r['code'] as String,
      percent: (r['percent'] as num).toInt(),
      maxUses: 1,
    );
  }

  @override
  Stream<List<PromoCode>> watchAll() => throw UnsupportedError('admin only');
  @override
  Future<void> create(PromoCode promo) => throw UnsupportedError('admin only');
  @override
  Future<void> update(PromoCode promo) => throw UnsupportedError('admin only');
}
