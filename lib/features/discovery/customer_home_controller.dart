import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/preferences/preferences_repository.dart';
import '../../core/recommendations/recommendation_repository.dart';
import '../../core/vendor_stats/vendor_stats_repository.dart';
import 'home_filter.dart';
import 'location_source.dart';
import 'nearby_cooks_source.dart';
import 'recommendation_refresher.dart';

enum HomeStatus { loading, ready, error }

/// State for Customer Home (AL-4). Loads once, then re-filters locally; it
/// fetches again only on retry, a pull to refresh, or a wider distance.
class CustomerHomeController extends ChangeNotifier {
  CustomerHomeController({
    required this.location,
    required this.nearby,
    required this.dishes,
    required this.stats,
    required this.recommendations,
    this.preferences,
    this.uid,
    this.refresher,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LocationSource location;
  final NearbyCooksSource nearby;
  final DishRepository dishes;
  final VendorStatsRepository stats;
  final RecommendationRepository recommendations;
  final PreferencesRepository? preferences;
  final String? uid;

  /// Rebuilds the cached For You ranking (AL-10). Never awaited by [load].
  final RecommendationRefresher? refresher;
  final DateTime Function() _now;

  /// A cached ranking older than this is refreshed in the background.
  static const recommendationMaxAge = Duration(hours: 24);

  HomeStatus status = HomeStatus.loading;

  /// GPS was denied or failed, so results are around [kCairoDefault].
  bool usingDefaultLocation = false;

  /// The data shown is cached or stale because the backend is unreachable.
  bool offline = false;

  /// A fetch is running while older results stay on screen.
  bool refreshing = false;

  HomeFilters _filters = const HomeFilters();
  HomeFilters get filters => _filters;

  List<CookCard> cooks = const [];
  List<ForYouItem> forYou = const [];

  GeoPoint2? _center;

  /// The point results are centred on (the GPS fix, or Cairo when unavailable).
  GeoPoint2? get center => _center;
  bool _prefsLoaded = false;
  bool _hasData = false;
  double _fetchedRadius = 0;
  List<NearbyCook> _nearby = const [];
  List<Dish> _dishes = const [];
  Map<String, VendorStats> _stats = const {};
  Recommendation? _recommendation;
  int _generation = 0;
  bool _disposed = false;
  bool _recommendationRequested = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Loads (or reloads) everything. [relocate] asks for the GPS position again.
  Future<void> load({bool relocate = false}) async {
    final gen = ++_generation;
    if (_hasData) {
      refreshing = true;
    } else {
      status = HomeStatus.loading;
    }
    _notify();
    try {
      if (_center == null || relocate) {
        GeoPoint2? here;
        try {
          here = await location.current();
        } catch (_) {
          here = null;
        }
        usingDefaultLocation = here == null;
        _center = here ?? kCairoDefault;
      }
      await _applySavedPreferences();
      final radius = _filters.maxDistanceKm;
      final result = await nearby.fetch(_center!, radius);
      final dishList = await dishes.watchVerifiedDishes().first;
      final statsMap = await _loadStats(result.cooks);
      final rec = await _loadRecommendation();
      if (gen != _generation || _disposed) return;
      _nearby = result.cooks;
      _fetchedRadius = radius;
      _dishes = dishList;
      _stats = statsMap;
      _recommendation = rec;
      _hasData = true;
      offline = result.fromCache;
      status = HomeStatus.ready;
      _recompute();
      _maybeRefreshRecommendations();
    } catch (_) {
      if (gen != _generation || _disposed) return;
      if (_hasData) {
        // Keep the last results on screen and say they may be out of date.
        offline = true;
        status = HomeStatus.ready;
      } else {
        status = HomeStatus.error;
      }
    } finally {
      if (gen == _generation) refreshing = false;
      _notify();
    }
  }

  Future<void> retry() => load(relocate: usingDefaultLocation);

  /// After the customer saves Preferences: start again from her saved
  /// limits (allergens, budget, distance) and reload.
  Future<void> reapplyPreferences() {
    _prefsLoaded = false;
    _filters = HomeFilters(query: _filters.query);
    return load();
  }

  void setFilters(HomeFilters next) {
    if (next == _filters) return;
    final needsFetch = _hasData && next.maxDistanceKm > _fetchedRadius;
    _filters = next;
    if (needsFetch) {
      load();
    } else {
      _recompute();
      _notify();
    }
  }

  void setQuery(String query) => setFilters(_filters.copyWith(query: query));

  void widenDistance() {
    if (_filters.canWiden) setFilters(_filters.widened());
  }

  void clearFilters() => setFilters(_filters.cleared());

  Future<void> _applySavedPreferences() async {
    if (_prefsLoaded) return;
    _prefsLoaded = true;
    final repo = preferences;
    final id = uid;
    if (repo == null || id == null) return;
    try {
      final saved = await repo.get(id);
      if (saved != null) {
        _filters = HomeFilters.fromPreferences(saved)
            .copyWith(query: _filters.query);
      }
    } catch (_) {
      // No saved preferences: keep the defaults.
    }
  }

  Future<Map<String, VendorStats>> _loadStats(List<NearbyCook> cooks) async {
    final entries = await Future.wait(
      cooks.map((c) async {
        try {
          return await stats.get(c.vendor.uid);
        } catch (_) {
          return null; // No rating shown for this cook.
        }
      }),
    );
    return {for (final s in entries.whereType<VendorStats>()) s.vendorId: s};
  }

  /// Reads the cached ranking only; never waits on the AI function.
  Future<Recommendation?> _loadRecommendation() async {
    final id = uid;
    if (id == null) return null;
    try {
      return await recommendations.get(id);
    } catch (_) {
      return null;
    }
  }

  /// True when the cached ranking is missing or older than a day.
  bool get recommendationStale {
    final rec = _recommendation;
    return rec == null ||
        _now().difference(rec.generatedAt) > recommendationMaxAge;
  }

  /// Fire-and-forget: Home and the For You row keep showing the cached doc;
  /// when the backend has written a new one, the row is re-read quietly.
  /// At most once per screen; failures are ignored (the old row stays).
  void _maybeRefreshRecommendations() {
    final r = refresher;
    final id = uid;
    final here = _center;
    if (r == null || id == null || here == null) return;
    if (_recommendationRequested || !recommendationStale) return;
    _recommendationRequested = true;
    unawaited(_refreshRecommendations(r, id, here));
  }

  Future<void> _refreshRecommendations(
    RecommendationRefresher r,
    String id,
    GeoPoint2 here,
  ) async {
    try {
      await r.refresh(here);
      final rec = await recommendations.get(id);
      if (_disposed || rec == null) return;
      _recommendation = rec;
      _recompute();
      _notify();
    } catch (_) {
      // Keep the cached row.
    }
  }

  /// Every verified cook within 50 km, for the map's grey "farther" pins.
  /// Separate from Home's list, which stays within the chosen distance.
  Future<List<CookCard>> loadFartherCooks() async {
    final result = await nearby.fetch(
      _center ?? kCairoDefault,
      HomeFilters.maxDistanceLimitKm,
    );
    return CookFeed.apply(
      cooks: result.cooks,
      dishes: const [],
      stats: _stats,
      filters: const HomeFilters(maxDistanceKm: HomeFilters.maxDistanceLimitKm),
    );
  }

  /// The distance Home currently searches within.
  double get nearKm => _filters.maxDistanceKm;

  void _recompute() {
    cooks = CookFeed.apply(
      cooks: _nearby,
      dishes: _dishes,
      stats: _stats,
      filters: _filters,
    );
    forYou = CookFeed.forYou(
      recommendation: _recommendation,
      dishes: _dishes,
      kitchenNames: {
        for (final c in _nearby) c.vendor.uid: c.vendor.kitchenName,
      },
      filters: _filters,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
