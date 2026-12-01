import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'vendor_stats_repository.dart';

class MockVendorStatsRepository implements VendorStatsRepository {
  final _s = MemoryStore<VendorStats>(SeedData.vendorStats, (e) => e.vendorId);

  @override
  Future<VendorStats?> get(String vendorId) async => _s.get(vendorId);
  @override
  Stream<VendorStats?> watch(String vendorId) => _s.watch(vendorId);
  @override
  Future<void> upsert(VendorStats stats) async => _s.put(stats);
}
