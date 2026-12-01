import '../models/models.dart';

abstract class VendorStatsRepository {
  Future<VendorStats?> get(String vendorId);
  Stream<VendorStats?> watch(String vendorId);
  Future<void> upsert(VendorStats stats);
}
