import '../models/models.dart';

abstract class InsightRepository {
  Future<Insight?> latest(String vendorId);
  Stream<List<Insight>> watchForVendor(String vendorId);
  Future<void> create(Insight insight);
}
