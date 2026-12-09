import 'package:cloud_functions/cloud_functions.dart';

import '../../features/discovery/home_filter.dart' show GeoPoint2;
import '../../features/discovery/recommendation_refresher.dart';

/// Calls the `getRecommendations` callable (codebase "discovery",
/// europe-west1). It writes recommendations/{uid}; nothing is returned here.
class FirebaseRecommendationRefresher implements RecommendationRefresher {
  FirebaseRecommendationRefresher([FirebaseFunctions? functions])
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');
  final FirebaseFunctions _functions;

  @override
  Future<void> refresh(GeoPoint2 here) async {
    await _functions
        .httpsCallable(
          'getRecommendations',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
        )
        .call<Map<String, dynamic>>({'lat': here.lat, 'lng': here.lng});
  }
}
