import 'home_filter.dart';

/// Asks the backend to rebuild the customer's cached For You ranking
/// (`getRecommendations`, AL-10). Customer Home calls it in the background
/// and keeps showing the cached doc meanwhile.
abstract class RecommendationRefresher {
  Future<void> refresh(GeoPoint2 here);
}

/// MOCK mode and tests: recommendations stay on seed data.
class NoRecommendationRefresher implements RecommendationRefresher {
  const NoRecommendationRefresher();
  @override
  Future<void> refresh(GeoPoint2 here) async {}
}
