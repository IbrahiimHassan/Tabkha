import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'recommendation_repository.dart';

class MockRecommendationRepository implements RecommendationRepository {
  final _s = MemoryStore<Recommendation>(SeedData.recommendations, (e) => e.uid);

  @override
  Future<Recommendation?> get(String uid) async => _s.get(uid);
  @override
  Stream<Recommendation?> watch(String uid) => _s.watch(uid);
  @override
  Future<void> save(Recommendation recommendation) async => _s.put(recommendation);
}
