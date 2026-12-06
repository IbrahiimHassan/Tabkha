import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/promo_codes/promo_code_repository.dart';
import 'promo_code_form.dart';

/// Active = live (on and not exhausted); Inactive = switched off or exhausted.
enum PromoFilter { all, active, inactive }

enum PromoSaveResult { saved, codeTaken, belowUsed, notFound, failed }

/// State for the admin promo codes screen (AL-9). Never writes usedCount.
class AdminPromoCodesController extends ChangeNotifier {
  AdminPromoCodesController({required this.promos});

  final PromoCodeRepository promos;

  List<PromoCode>? _codes;
  StreamSubscription<List<PromoCode>>? _sub;
  bool _failed = false;
  bool _disposed = false;

  String query = '';

  /// Code with a toggle write in flight.
  String? toggling;

  bool get loading => !_failed && _codes == null;
  bool get failed => _failed && _codes == null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    _sub?.cancel();
    _codes = null;
    _failed = false;
    _notify();
    _sub = promos.watchAll().listen(
      (list) {
        _codes = list;
        _notify();
      },
      onError: (Object _) {
        _failed = true;
        _notify();
      },
    );
  }

  void setQuery(String q) {
    if (q == query) return;
    query = q;
    _notify();
  }

  List<PromoCode> get all => _codes ?? const [];

  PromoSummary get summary => PromoSummary.of(all);

  bool _inFilter(PromoCode p, PromoFilter f) => switch (f) {
    PromoFilter.all => true,
    PromoFilter.active => isLive(p),
    PromoFilter.inactive => !isLive(p),
  };

  int count(PromoFilter f) => all.where((p) => _inFilter(p, f)).length;

  List<PromoCode> entries(PromoFilter f) {
    final q = normalizePromoCode(query);
    return all
        .where((p) => _inFilter(p, f) && (q.isEmpty || p.code.contains(q)))
        .toList()
      ..sort((a, b) => a.code.compareTo(b.code));
  }

  /// [code], [percent] and [maxUses] must already be validated.
  Future<PromoSaveResult> create({
    required String code,
    required int percent,
    required int maxUses,
  }) async {
    final c = normalizePromoCode(code);
    try {
      // Islam's mock create() would overwrite; check first. The Firestore
      // repository also refuses duplicates atomically.
      if (await promos.get(c) != null) return PromoSaveResult.codeTaken;
      await promos.create(
        PromoCode(
          code: c,
          percent: percent,
          maxUses: maxUses,
          usedCount: 0,
          active: true,
        ),
      );
      return PromoSaveResult.saved;
    } on PromoCodeExistsException {
      return PromoSaveResult.codeTaken;
    } catch (_) {
      return PromoSaveResult.failed;
    }
  }

  /// Edits percent and maxUses, starting from the latest stored code so a
  /// redemption that happened meanwhile is respected.
  Future<PromoSaveResult> edit(
    String code, {
    required int percent,
    required int maxUses,
  }) async {
    try {
      final latest = await promos.get(code);
      if (latest == null) return PromoSaveResult.notFound;
      if (maxUses < latest.usedCount) return PromoSaveResult.belowUsed;
      await promos.update(latest.copyWith(percent: percent, maxUses: maxUses));
      return PromoSaveResult.saved;
    } catch (_) {
      return PromoSaveResult.failed;
    }
  }

  /// Turns a code on or off. An exhausted code can't be switched on.
  Future<PromoSaveResult> setActive(String code, bool active) async {
    if (toggling != null) return PromoSaveResult.failed;
    toggling = code;
    _notify();
    try {
      final latest = await promos.get(code);
      if (latest == null) return PromoSaveResult.notFound;
      if (active && isExhausted(latest)) return PromoSaveResult.failed;
      await promos.update(latest.copyWith(active: active));
      return PromoSaveResult.saved;
    } catch (_) {
      return PromoSaveResult.failed;
    } finally {
      toggling = null;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
