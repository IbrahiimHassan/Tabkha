import 'package:flutter/foundation.dart';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/preferences/preferences_repository.dart';
import '../../core/vendor_stats/vendor_stats_repository.dart';
import 'home_filter.dart';
import 'location_source.dart';
import 'nearby_cooks_source.dart';

/// Route `extra` for /search: Home's current filters, and whether to open
/// the filter sheet straight away (Home's filter button).
class SearchArgs {
  const SearchArgs({this.filters, this.openFilters = false});
  final HomeFilters? filters;
  final bool openFilters;
}

enum SearchTab { dishes, cooks }

enum SearchStatus { loading, ready, error }

/// State for Search (AL-5). Same data as Customer Home; results are
/// filtered and sorted locally.
class SearchScreenController extends ChangeNotifier {
  SearchScreenController({
    required this.location,
    required this.nearby,
    required this.dishes,
    required this.stats,
    this.preferences,
    this.uid,
    HomeFilters? initialFilters,
  }) : _filters = initialFilters ?? const HomeFilters(),
       _prefillFromPreferences = initialFilters == null;

  final LocationSource location;
  final NearbyCooksSource nearby;
  final DishRepository dishes;
  final VendorStatsRepository stats;
  final PreferencesRepository? preferences;
  final String? uid;

  SearchStatus status = SearchStatus.loading;
  SearchTab tab = SearchTab.dishes;
  SearchSort sort = SearchSort.nearest;

  HomeFilters _filters;
  HomeFilters get filters => _filters;

  /// The customer's "I prefer" tags: a "Matches your taste" boost only.
  Set<String> tasteTags = const {};

  bool _prefillFromPreferences;
  bool _prefsLoaded = false;
  GeoPoint2? _center;
  double _fetchedRadius = 0;
  List<NearbyCook> _nearby = const [];
  List<Dish> _dishes = const [];
  Map<String, VendorStats> _stats = const {};
  int _generation = 0;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final gen = ++_generation;
    status = SearchStatus.loading;
    _notify();
    try {
      if (_center == null) {
        GeoPoint2? here;
        try {
          here = await location.current();
        } catch (_) {
          here = null;
        }
        _center = here ?? kCairoDefault;
      }
      await _loadPreferences();
      final radius = _filters.maxDistanceKm;
      final result = await nearby.fetch(_center!, radius);
      final dishList = await dishes.watchVerifiedDishes().first;
      final statsMap = <String, VendorStats>{};
      await Future.wait(
        result.cooks.map((c) async {
          try {
            final s = await stats.get(c.vendor.uid);
            if (s != null) statsMap[s.vendorId] = s;
          } catch (_) {
            // Unrated in the results.
          }
        }),
      );
      if (gen != _generation || _disposed) return;
      _nearby = result.cooks;
      _fetchedRadius = radius;
      _dishes = dishList;
      _stats = statsMap;
      status = SearchStatus.ready;
    } catch (_) {
      if (gen != _generation || _disposed) return;
      status = SearchStatus.error;
    }
    _notify();
  }

  Future<void> _loadPreferences() async {
    if (_prefsLoaded) return;
    _prefsLoaded = true;
    final repo = preferences;
    final id = uid;
    if (repo == null || id == null) return;
    try {
      final saved = await repo.get(id);
      if (saved == null) return;
      tasteTags = saved.preferredTags
          .map((t) => t.trim().toLowerCase())
          .toSet();
      if (_prefillFromPreferences) {
        _filters = HomeFilters.fromPreferences(saved)
            .copyWith(query: _filters.query);
        _prefillFromPreferences = false;
      }
    } catch (_) {
      // No saved preferences: keep the defaults.
    }
  }

  /// After Preferences is saved: start again from the saved limits.
  Future<void> reapplyPreferences() {
    _prefsLoaded = false;
    _prefillFromPreferences = true;
    _filters = HomeFilters(query: _filters.query);
    return load();
  }

  void setFilters(HomeFilters next) {
    if (next == _filters) return;
    final needsFetch =
        status == SearchStatus.ready && next.maxDistanceKm > _fetchedRadius;
    _filters = next;
    if (needsFetch) {
      load();
    } else {
      _notify();
    }
  }

  void setQuery(String q) => setFilters(_filters.copyWith(query: q));

  void setTab(SearchTab t) {
    if (t == tab) return;
    tab = t;
    _notify();
  }

  void setSort(SearchSort s) {
    if (s == sort) return;
    sort = s;
    _notify();
  }

  List<DishResult> get dishResults => CookFeed.searchDishes(
    cooks: _nearby,
    dishes: _dishes,
    stats: _stats,
    filters: _filters,
    tasteTags: tasteTags,
    sort: sort,
  );

  List<CookCard> get cookResults => CookFeed.sortCooks(
    CookFeed.apply(
      cooks: _nearby,
      dishes: _dishes,
      stats: _stats,
      filters: _filters,
    ),
    sort,
    tasteTags: tasteTags,
  );

  int get resultCount =>
      tab == SearchTab.dishes ? dishResults.length : cookResults.length;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
