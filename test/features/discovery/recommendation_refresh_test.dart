import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/recommendations/mock_recommendation_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/features/discovery/customer_home_controller.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/location_source.dart';
import 'package:tabkha/features/discovery/nearby_cooks_source.dart';
import 'package:tabkha/features/discovery/recommendation_refresher.dart';

const _maadi = GeoPoint2(29.96, 31.257);

// Seed: Sara (cust_1) has a cached ranking [dish_1] generated 2026-12-01.
final _seedGeneratedAt = DateTime(2026, 12, 1);

/// A refresher the test finishes by hand; [onRefresh] plays the backend.
class _ManualRefresher implements RecommendationRefresher {
  final calls = <GeoPoint2>[];
  final _done = Completer<void>();
  Future<void> Function()? onRefresh;
  bool fail = false;

  void finish() => _done.complete();

  @override
  Future<void> refresh(GeoPoint2 here) async {
    calls.add(here);
    await _done.future;
    if (fail) throw StateError('function failed');
    await onRefresh?.call();
  }
}

({CustomerHomeController home, MockRecommendationRepository recs}) _home(
  _ManualRefresher refresher, {
  required DateTime now,
  String uid = SeedData.customer1Id,
}) {
  final recs = MockRecommendationRepository();
  final home = CustomerHomeController(
    location: const FixedLocationSource(_maadi),
    nearby: MockNearbyCooksSource(),
    dishes: MockDishRepository(),
    stats: MockVendorStatsRepository(),
    recommendations: recs,
    uid: uid,
    refresher: refresher,
    now: () => now,
  );
  addTearDown(home.dispose);
  return (home: home, recs: recs);
}

List<String> _forYouIds(CustomerHomeController h) =>
    h.forYou.map((i) => i.dish.id).toList();

void main() {
  test(
    'a stale cached ranking is refreshed in the background; load does not wait',
    () async {
      final r = _ManualRefresher();
      final (:home, :recs) = _home(r, now: DateTime(2026, 12, 5));
      await home.load(); // completes although the refresh never has
      expect(home.status, HomeStatus.ready);
      expect(home.cooks, isNotEmpty);
      expect(_forYouIds(home), [
        'dish_1',
      ], reason: 'the cached row shows meanwhile');
      expect(r.calls, [_maadi]);

      // The backend writes a new ranking, then the call returns.
      r.onRefresh = () => recs.save(
        Recommendation(
          uid: SeedData.customer1Id,
          generatedAt: DateTime(2026, 12, 5),
          ranking: const [
            RankedDish(dishId: 'dish_3', reason: 'Because you like vegan'),
          ],
        ),
      );
      var notified = 0;
      home.addListener(() => notified++);
      r.finish();
      await pumpEventQueue();
      expect(_forYouIds(home), ['dish_3']);
      expect(home.forYou.single.reason, 'Because you like vegan');
      expect(notified, greaterThan(0));
    },
  );

  test('a ranking from the last 24 hours is not refreshed', () async {
    final r = _ManualRefresher();
    final (:home, recs: _) = _home(
      r,
      now: _seedGeneratedAt.add(const Duration(hours: 23)),
    );
    await home.load();
    expect(home.recommendationStale, isFalse);
    expect(r.calls, isEmpty);
  });

  test('no cached ranking at all: refreshed', () async {
    final r = _ManualRefresher();
    final (:home, recs: _) = _home(
      r,
      now: DateTime(2026, 12, 5),
      uid: SeedData.customer2Id,
    );
    await home.load();
    expect(home.forYou, isEmpty);
    expect(r.calls, hasLength(1));
  });

  test('a failed refresh keeps the cached row and the screen state', () async {
    final r = _ManualRefresher()..fail = true;
    final (:home, recs: _) = _home(r, now: DateTime(2026, 12, 5));
    await home.load();
    r.finish();
    await pumpEventQueue();
    expect(home.status, HomeStatus.ready);
    expect(_forYouIds(home), ['dish_1']);
  });

  test('asked at most once per screen, even after reloads', () async {
    final r = _ManualRefresher();
    final (:home, recs: _) = _home(r, now: DateTime(2026, 12, 5));
    await home.load();
    await home.load(relocate: true);
    home.widenDistance();
    await pumpEventQueue();
    expect(r.calls, hasLength(1));
  });
}
