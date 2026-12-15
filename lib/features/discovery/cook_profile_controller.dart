import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/reviews/review_repository.dart';
import '../../core/vendor_stats/vendor_stats_repository.dart';
import 'home_filter.dart';
import 'kitchen_source.dart';
import 'location_source.dart';

enum ProfileStatus { loading, ready, unavailable, error }

/// State for Cook Profile (AL-6).
class CookProfileController extends ChangeNotifier {
  CookProfileController({
    required this.vendorId,
    required this.kitchens,
    required this.dishes,
    required this.stats,
    required this.reviews,
    this.location,
    this.distanceKm,
  });

  final String vendorId;
  final KitchenSource kitchens;
  final DishRepository dishes;
  final VendorStatsRepository stats;
  final ReviewRepository reviews;

  /// Used only when no distance was handed over (e.g. a deep link).
  final LocationSource? location;

  ProfileStatus status = ProfileStatus.loading;
  Vendor? vendor;
  VendorStats? vendorStats;

  /// Her available, verified dishes.
  List<Dish> menu = const [];

  /// Newest first.
  List<Review> reviewList = const [];
  bool reviewsFailed = false;

  /// Handed over from Customer Home, or filled in from GPS after loading.
  double? distanceKm;

  int _generation = 0;
  bool _disposed = false;
  StreamSubscription<List<Dish>>? _menuSubscription;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final gen = ++_generation;
    status = ProfileStatus.loading;
    _notify();
    try {
      final previous = _menuSubscription;
      _menuSubscription = null;
      await previous?.cancel();
      if (gen != _generation || _disposed) return;
      final v = await kitchens.fetch(vendorId);
      if (gen != _generation || _disposed) return;
      if (v == null) {
        status = ProfileStatus.unavailable;
        _notify();
        return;
      }
      final firstMenu = Completer<void>();
      var metadataLoaded = false;
      var menuFailed = false;
      // Firestore can emit an empty or stale local cache before the server
      // responds. Keep listening so that snapshot cannot freeze the menu.
      _menuSubscription = dishes.watchVerifiedDishes().listen(
        (list) {
          if (gen != _generation || _disposed) return;
          menu = list
              .where(
                (d) =>
                    d.vendorId == vendorId && d.isAvailable && d.vendorVerified,
              )
              .toList();
          menuFailed = false;
          if (!firstMenu.isCompleted) firstMenu.complete();
          if (metadataLoaded) {
            status = ProfileStatus.ready;
            _notify();
          }
        },
        onError: (Object error, StackTrace stack) {
          if (gen != _generation || _disposed) return;
          menuFailed = true;
          if (!firstMenu.isCompleted) firstMenu.completeError(error, stack);
          if (metadataLoaded) {
            status = ProfileStatus.error;
            _notify();
          }
        },
      );
      final results = await Future.wait([
        firstMenu.future,
        _loadStats(),
        _loadReviews(),
      ]);
      if (gen != _generation || _disposed) return;
      vendor = v;
      vendorStats = results[1] as VendorStats?;
      final r = results[2] as List<Review>?;
      reviewsFailed = r == null;
      reviewList = r ?? const [];
      metadataLoaded = true;
      status = menuFailed ? ProfileStatus.error : ProfileStatus.ready;
      _notify();
      if (distanceKm == null) unawaited(_locate(v));
    } catch (_) {
      if (gen != _generation || _disposed) return;
      unawaited(_menuSubscription?.cancel());
      _menuSubscription = null;
      status = ProfileStatus.error;
      _notify();
    }
  }

  /// Retries only the reviews tab.
  Future<void> reloadReviews() async {
    final r = await _loadReviews();
    if (_disposed) return;
    reviewsFailed = r == null;
    reviewList = r ?? const [];
    _notify();
  }

  Future<VendorStats?> _loadStats() async {
    try {
      return await stats.get(vendorId);
    } catch (_) {
      return null; // Header shows "New"; summary card shows "No summary yet".
    }
  }

  Future<List<Review>?> _loadReviews() async {
    try {
      final list = await reviews.listForVendor(vendorId);
      return [...list]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return null;
    }
  }

  /// Distance from the customer's GPS; left empty when location is denied
  /// (a Cairo-default distance would be misleading here).
  Future<void> _locate(Vendor v) async {
    final source = location;
    if (source == null) return;
    try {
      final here = await source.current();
      if (here == null || _disposed) return;
      distanceKm = CookFeed.haversineKm(here, GeoPoint2(v.geo.lat, v.geo.lng));
      _notify();
    } catch (_) {
      // No distance shown.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_menuSubscription?.cancel());
    super.dispose();
  }
}
