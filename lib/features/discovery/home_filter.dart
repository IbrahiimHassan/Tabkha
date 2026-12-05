import 'dart:math' as math;

import '../../core/models/models.dart';
import '../../services/location/geocoding_service.dart' show GeoPoint2;

export '../../services/location/geocoding_service.dart' show GeoPoint2;

/// Used when GPS is denied or unavailable: Tahrir Square, Cairo.
const kCairoDefault = GeoPoint2(30.0444, 31.2357);

/// Diet tags a customer can filter by (values match `dishes.tags`).
const kDietOptions = ['healthy', 'vegetarian', 'vegan', 'spicy', 'low-carb'];

/// Allergens a customer can exclude (values match `dishes.allergens`).
const kAllergenOptions = [
  'gluten',
  'dairy',
  'nuts',
  'eggs',
  'seafood',
  'soy',
  'sesame',
];

const kPriceOptions = <double>[50, 100, 150, 200];
const kRatingOptions = <double>[3.5, 4, 4.5];
const kDistanceOptions = <double>[2, 5, 10, 20, 50];

/// The filters on Customer Home. Immutable; null means "any".
class HomeFilters {
  static const defaultDistanceKm = 10.0;
  static const widenStepKm = 5.0;
  static const maxDistanceLimitKm = 50.0;

  final String? diet;
  final Set<String> avoidAllergens;
  final double? maxPrice;
  final double? minRating;
  final double maxDistanceKm;
  final String query;

  const HomeFilters({
    this.diet,
    this.avoidAllergens = const {},
    this.maxPrice,
    this.minRating,
    this.maxDistanceKm = defaultDistanceKm,
    this.query = '',
  });

  /// Starts from the customer's saved preferences, when there are any.
  factory HomeFilters.fromPreferences(Preferences? p) => p == null
      ? const HomeFilters()
      : HomeFilters(
          diet: p.diet,
          avoidAllergens: p.avoidAllergens.map(_norm).toSet(),
          maxPrice: p.budget,
          maxDistanceKm: (p.maxDistance ?? defaultDistanceKm)
              .clamp(0.5, maxDistanceLimitKm)
              .toDouble(),
        );

  HomeFilters copyWith({
    String? Function()? diet,
    Set<String>? avoidAllergens,
    double? Function()? maxPrice,
    double? Function()? minRating,
    double? maxDistanceKm,
    String? query,
  }) => HomeFilters(
    diet: diet == null ? this.diet : diet(),
    avoidAllergens: avoidAllergens ?? this.avoidAllergens,
    maxPrice: maxPrice == null ? this.maxPrice : maxPrice(),
    minRating: minRating == null ? this.minRating : minRating(),
    maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
    query: query ?? this.query,
  );

  HomeFilters toggleAllergen(String allergen) {
    final next = {...avoidAllergens};
    if (!next.remove(allergen)) next.add(allergen);
    return copyWith(avoidAllergens: next);
  }

  bool get canWiden => maxDistanceKm < maxDistanceLimitKm;

  /// The next distance step, capped at [maxDistanceLimitKm].
  HomeFilters widened() => copyWith(
    maxDistanceKm: math.min(maxDistanceKm + widenStepKm, maxDistanceLimitKm),
  );

  /// True when a filter narrows the cooks by their dishes.
  bool get filtersDishes =>
      diet != null || avoidAllergens.isNotEmpty || maxPrice != null;

  /// Diet, allergens, price and rating, without distance or search text.
  bool get hasNarrowingFilters => filtersDishes || minRating != null;

  /// Keeps distance and search text, drops the rest.
  HomeFilters cleared() =>
      HomeFilters(maxDistanceKm: maxDistanceKm, query: query);

  @override
  bool operator ==(Object other) =>
      other is HomeFilters &&
      other.diet == diet &&
      other.maxPrice == maxPrice &&
      other.minRating == minRating &&
      other.maxDistanceKm == maxDistanceKm &&
      other.query == query &&
      other.avoidAllergens.length == avoidAllergens.length &&
      other.avoidAllergens.containsAll(avoidAllergens);

  @override
  int get hashCode => Object.hash(
    diet,
    maxPrice,
    minRating,
    maxDistanceKm,
    query,
    Object.hashAllUnordered(avoidAllergens),
  );
}

/// A verified cook returned by the nearby query, with its distance.
class NearbyCook {
  final Vendor vendor;
  final double distanceKm;
  const NearbyCook(this.vendor, this.distanceKm);
}

/// One row in "Verified cooks near you".
class CookCard {
  final Vendor vendor;
  final double distanceKm;

  /// Null when the cook has no ratings yet.
  final double? rating;
  final int ratingCount;

  /// The cook's available dishes that pass the current filters.
  final List<Dish> dishes;

  const CookCard({
    required this.vendor,
    required this.distanceKm,
    required this.rating,
    required this.ratingCount,
    required this.dishes,
  });

  /// Most common dish tags, for the "Home-style • Healthy" line.
  List<String> topTags([int n = 2]) {
    final counts = <String, int>{};
    for (final d in dishes) {
      for (final t in d.tags) {
        counts[_norm(t)] = (counts[_norm(t)] ?? 0) + 1;
      }
    }
    final tags = counts.keys.toList()
      ..sort((a, b) {
        final c = counts[b]!.compareTo(counts[a]!);
        return c != 0 ? c : a.compareTo(b);
      });
    return tags.take(n).toList();
  }
}

/// One card in the "For You" row.
class ForYouItem {
  final Dish dish;
  final String reason;

  /// Null when the cook is outside the loaded nearby list.
  final String? kitchenName;
  const ForYouItem({
    required this.dish,
    required this.reason,
    this.kitchenName,
  });
}

String _norm(String s) => s.trim().toLowerCase();

/// Customer Home's filter, distance and sort logic. Pure Dart, no Flutter.
class CookFeed {
  CookFeed._();

  static const _earthRadiusKm = 6371.0;

  /// Great-circle distance in kilometres.
  static double haversineKm(GeoPoint2 a, GeoPoint2 b) {
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(b.lat - a.lat);
    final dLng = rad(b.lng - a.lng);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.lat)) *
            math.cos(rad(b.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * _earthRadiusKm * math.asin(math.min(1, math.sqrt(h)));
  }

  /// Verified cooks within [radiusKm] of [center], nearest first. The mock
  /// query uses this directly; the Firestore query narrows by geohash first.
  static List<NearbyCook> nearby(
    Iterable<Vendor> vendors,
    GeoPoint2 center,
    double radiusKm,
  ) {
    final out = <NearbyCook>[];
    for (final v in vendors) {
      if (!isListable(v)) continue;
      final d = haversineKm(center, GeoPoint2(v.geo.lat, v.geo.lng));
      if (d <= radiusKm) out.add(NearbyCook(v, d));
    }
    out.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return out;
  }

  /// Only verified kitchens are shown to customers.
  static bool isListable(Vendor v) =>
      v.isVerified && v.verificationStatus == VerificationStatus.verified;

  static bool matchesDiet(Dish d, String? diet) {
    if (diet == null) return true;
    final tags = d.tags.map(_norm).toSet();
    final want = _norm(diet);
    // Vegan food is also vegetarian.
    return tags.contains(want) ||
        (want == 'vegetarian' && tags.contains('vegan'));
  }

  static bool isAllergenSafe(Dish d, Set<String> avoid) =>
      avoid.isEmpty || !d.allergens.any((a) => avoid.contains(_norm(a)));

  static bool dishMatches(Dish d, HomeFilters f) =>
      d.isAvailable &&
      d.vendorVerified &&
      matchesDiet(d, f.diet) &&
      isAllergenSafe(d, f.avoidAllergens) &&
      (f.maxPrice == null || d.price <= f.maxPrice!);

  static bool _matchesQuery(Vendor v, List<Dish> dishes, String query) {
    final q = _norm(query);
    if (q.isEmpty) return true;
    if (_norm(v.kitchenName).contains(q)) return true;
    return dishes.any(
      (d) =>
          _norm(d.titleEn).contains(q) ||
          _norm(d.titleAr).contains(q) ||
          d.tags.any((t) => _norm(t).contains(q)),
    );
  }

  /// Applies [filters] to the nearby cooks and sorts them by distance (then
  /// rating, then name). When a dish filter is on, a cook stays only if at
  /// least one of their dishes passes it.
  static List<CookCard> apply({
    required List<NearbyCook> cooks,
    required List<Dish> dishes,
    required Map<String, VendorStats> stats,
    required HomeFilters filters,
  }) {
    final byVendor = <String, List<Dish>>{};
    for (final d in dishes) {
      byVendor.putIfAbsent(d.vendorId, () => []).add(d);
    }
    final out = <CookCard>[];
    for (final c in cooks) {
      if (!isListable(c.vendor)) continue;
      if (c.distanceKm > filters.maxDistanceKm) continue;
      final s = stats[c.vendor.uid];
      final rated = s != null && s.ratingCount > 0;
      if (filters.minRating != null &&
          (!rated || s.ratingAvg < filters.minRating!)) {
        continue;
      }
      final matching = (byVendor[c.vendor.uid] ?? const <Dish>[])
          .where((d) => dishMatches(d, filters))
          .toList();
      if (filters.filtersDishes && matching.isEmpty) continue;
      if (!_matchesQuery(c.vendor, matching, filters.query)) continue;
      out.add(
        CookCard(
          vendor: c.vendor,
          distanceKm: c.distanceKm,
          rating: rated ? s.ratingAvg : null,
          ratingCount: rated ? s.ratingCount : 0,
          dishes: matching,
        ),
      );
    }
    out.sort((a, b) {
      final d = a.distanceKm.compareTo(b.distanceKm);
      if (d != 0) return d;
      final r = (b.rating ?? 0).compareTo(a.rating ?? 0);
      if (r != 0) return r;
      return a.vendor.kitchenName.compareTo(b.vendor.kitchenName);
    });
    return out;
  }

  /// Turns a cached recommendation into "For You" cards, in ranked order.
  /// Skips dishes that are gone, unavailable, or contain an excluded allergen.
  static List<ForYouItem> forYou({
    required Recommendation? recommendation,
    required List<Dish> dishes,
    required Map<String, String> kitchenNames,
    required HomeFilters filters,
  }) {
    if (recommendation == null) return const [];
    final byId = {for (final d in dishes) d.id: d};
    final out = <ForYouItem>[];
    final seen = <String>{};
    for (final r in recommendation.ranking) {
      final d = byId[r.dishId];
      if (d == null || !seen.add(d.id)) continue;
      if (!d.isAvailable || !d.vendorVerified) continue;
      if (!isAllergenSafe(d, filters.avoidAllergens)) continue;
      out.add(
        ForYouItem(
          dish: d,
          reason: r.reason,
          kitchenName: kitchenNames[d.vendorId],
        ),
      );
    }
    return out;
  }
}
