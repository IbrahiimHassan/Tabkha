import '../models/models.dart';

abstract class RecommendationRepository {
  Future<Recommendation?> get(String uid);
  Stream<Recommendation?> watch(String uid);

  /// Mock stands in for the `getRecommendations` function's cached write.
  Future<void> save(Recommendation recommendation);
}
