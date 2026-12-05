import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/recommendations/mock_recommendation_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/features/discovery/customer_home_controller.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/location_source.dart';
import 'package:tabkha/features/discovery/nearby_cooks_source.dart';

/// Where the seeded verified cook (Umm Karim) lives.
const _maadi = GeoPoint2(29.96, 31.257);

CustomerHomeController _seeded(LocationSource location) =>
    CustomerHomeController(
      location: location,
      nearby: MockNearbyCooksSource(),
      dishes: MockDishRepository(),
      stats: MockVendorStatsRepository(),
      recommendations: MockRecommendationRepository(),
      uid: SeedData.customer1Id,
    );

void main() {
  test('MOCK seed data in Maadi lists Umm Karim', () async {
    final home = _seeded(const FixedLocationSource(_maadi));
    addTearDown(home.dispose);
    await home.load();
    expect(home.status, HomeStatus.ready);
    expect(home.usingDefaultLocation, isFalse);
    expect(home.cooks.map((c) => c.vendor.uid), [SeedData.verifiedCookId]);
  });

  test('tapping the location pill re-reads GPS; widening re-queries', () async {
    final gps = _SequenceLocation([const GeoPoint2(37.42, -122.08), _maadi]);
    final home = _seeded(gps);
    addTearDown(home.dispose);
    await home.load();
    expect(home.cooks, isEmpty);
    await home.load(relocate: true);
    expect(gps.calls, 2);
    expect(home.cooks.map((c) => c.vendor.uid), [SeedData.verifiedCookId]);
  });
}

class _SequenceLocation implements LocationSource {
  _SequenceLocation(this.points);
  final List<GeoPoint2?> points;
  int calls = 0;
  @override
  Future<GeoPoint2?> current() async =>
      points[(calls++).clamp(0, points.length - 1)];
}
