import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'review_repository.dart';

class MockReviewRepository implements ReviewRepository {
  final _s = MemoryStore<Review>(SeedData.reviews, (e) => e.id);

  @override
  Future<Review?> get(String id) async => _s.get(id);
  @override
  Stream<List<Review>> watchForVendor(String vendorId) => _s.watchAll((r) => r.vendorId == vendorId);
  @override
  Future<List<Review>> listForVendor(String vendorId) async => _s.all((r) => r.vendorId == vendorId);
  @override
  Future<bool> existsForOrder(String orderId) async => _s.all((r) => r.orderId == orderId).isNotEmpty;
  @override
  Future<void> create(Review review) async => _s.put(review);
}
