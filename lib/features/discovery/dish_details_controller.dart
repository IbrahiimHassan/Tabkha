import 'package:flutter/foundation.dart';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/vendor_stats/vendor_stats_repository.dart';
import 'kitchen_source.dart';

enum DishStatus { loading, ready, unavailable, error }

/// Route `extra` set by Cook Profile when it opens a dish, so tapping the
/// cook card goes back to that profile instead of stacking a new one.
class FromCookProfile {
  const FromCookProfile(this.vendorId);
  final String vendorId;
}

/// State for Dish Details (AL-7).
class DishDetailsController extends ChangeNotifier {
  DishDetailsController({
    required this.dishId,
    required this.kitchens,
    required this.dishes,
    required this.stats,
  });

  static const maxQuantity = 99;

  final String dishId;
  final KitchenSource kitchens;
  final DishRepository dishes;
  final VendorStatsRepository stats;

  DishStatus status = DishStatus.loading;
  Dish? dish;
  Vendor? vendor;
  VendorStats? vendorStats;
  int quantity = 1;

  int _generation = 0;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final gen = ++_generation;
    status = DishStatus.loading;
    _notify();
    try {
      // Customers may only read verified, available dishes (firestore.rules),
      // so a direct get() would fail for the rest. Anything not in this list
      // is "unavailable".
      final list = await dishes.watchVerifiedDishes().first;
      final d = list
          .where((d) => d.id == dishId && d.isAvailable && d.vendorVerified)
          .firstOrNull;
      final v = d == null ? null : await kitchens.fetch(d.vendorId);
      if (gen != _generation || _disposed) return;
      if (d == null || v == null || v.uid != d.vendorId) {
        status = DishStatus.unavailable;
        _notify();
        return;
      }
      VendorStats? s;
      try {
        s = await stats.get(v.uid);
      } catch (_) {
        s = null; // Rating chip is hidden.
      }
      if (gen != _generation || _disposed) return;
      dish = d;
      vendor = v;
      vendorStats = s;
      status = DishStatus.ready;
    } catch (_) {
      if (gen != _generation || _disposed) return;
      status = DishStatus.error;
    }
    _notify();
  }

  bool get canDecrease => quantity > 1;
  bool get canIncrease => quantity < maxQuantity;

  void increase() {
    if (!canIncrease) return;
    quantity++;
    _notify();
  }

  void decrease() {
    if (!canDecrease) return;
    quantity--;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
