import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/subscription.dart';
import '../../core/subscriptions/subscription_repository.dart';

bool hasPremium(Subscription? subscription, {DateTime? now}) =>
    subscription?.plan == 'premium' &&
    const {'simulated', 'active'}.contains(subscription?.status) &&
    (subscription?.renewsAt == null ||
        subscription!.renewsAt!.isAfter(now ?? DateTime.now()));

/// A single cook's plan; account changes replace and dispose this controller.
class PremiumController extends ChangeNotifier {
  PremiumController(this.repository, this.vendorId);
  final SubscriptionRepository repository;
  final String vendorId;
  StreamSubscription<Subscription?>? _subscription;
  Timer? _expiryTimer;
  int _generation = 0;
  bool _disposed = false;
  Subscription? subscription;
  bool loading = true;
  bool saving = false;
  bool loadFailed = false;
  bool saveFailed = false;

  bool get premium => hasPremium(subscription);
  bool get managed =>
      subscription?.plan == 'premium' && subscription?.status == 'active';
  bool get expired =>
      subscription?.plan == 'premium' &&
      subscription?.renewsAt != null &&
      !subscription!.renewsAt!.isAfter(DateTime.now());
  bool get canChange => !loading && !saving && !loadFailed && !managed;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _watchExpiry() {
    _expiryTimer?.cancel();
    final until = subscription?.renewsAt;
    if (until == null || !until.isAfter(DateTime.now())) return;
    // Rebuild the gate when a managed plan expires even without a new snapshot.
    final remaining = until.difference(DateTime.now());
    final delay = remaining > const Duration(days: 1)
        ? const Duration(days: 1)
        : remaining;
    _expiryTimer = Timer(delay + const Duration(milliseconds: 1), () {
      _watchExpiry();
      _notify();
    });
  }

  void start() {
    if (_disposed) return;
    final generation = ++_generation;
    unawaited(_subscription?.cancel());
    _expiryTimer?.cancel();
    loading = true;
    loadFailed = false;
    _notify();
    try {
      _subscription = repository
          .watch(vendorId)
          .listen(
            (value) {
              if (_disposed || generation != _generation) return;
              subscription = value?.vendorId == vendorId ? value : null;
              _watchExpiry();
              loading = false;
              loadFailed = false;
              _notify();
            },
            onError: (Object error) {
              if (_disposed || generation != _generation) return;
              loading = false;
              loadFailed = true;
              subscription = null;
              _expiryTimer?.cancel();
              _notify();
            },
          );
    } catch (_) {
      loading = false;
      loadFailed = true;
      subscription = null;
      _notify();
    }
  }

  Future<void> setPremium(bool enabled) async {
    if (_disposed || !canChange) return;
    saving = true;
    saveFailed = false;
    _notify();
    try {
      await repository.upsert(
        Subscription(
          vendorId: vendorId,
          plan: enabled ? 'premium' : 'free',
          status: 'simulated',
        ),
      );
      // The watch stream remains authoritative, including after callable errors.
    } catch (_) {
      if (!_disposed) saveFailed = true;
    } finally {
      if (!_disposed) {
        saving = false;
        _notify();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _expiryTimer?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
