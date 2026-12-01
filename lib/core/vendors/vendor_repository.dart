import '../models/models.dart';

abstract class VendorRepository {
  Future<Vendor?> get(String uid);
  Stream<Vendor?> watch(String uid);
  Future<List<Vendor>> list({VerificationStatus? status});

  /// Customers' feed: verified cooks only.
  Stream<List<Vendor>> watchVerified();

  /// Admin queue.
  Stream<List<Vendor>> watchByStatus(VerificationStatus status);

  Future<void> create(Vendor vendor);
  Future<void> update(Vendor vendor);

  /// The single cross-owner write: admin sets verificationStatus/rejectionReason.
  Future<void> setVerification(String uid, VerificationStatus status, {String? rejectionReason});
}
