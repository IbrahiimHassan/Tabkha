import '../models/models.dart';

abstract class InsightRepository {
  Future<Insight?> latest(String vendorId);
  Stream<List<Insight>> watchForVendor(String vendorId);

  /// Ensures a current report exists; the stream delivers the result.
  Future<void> requestLatest(String vendorId);
  Future<void> create(Insight insight);
}
