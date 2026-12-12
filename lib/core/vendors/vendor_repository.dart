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
  Future<void> setVerification(
    String uid,
    VerificationStatus status, {
    String? rejectionReason,
  });

  /// A rejected cook puts her corrected application back in the admin queue
  /// (rejected -> pending). Server-side because verificationStatus is
  /// server-owned in firestore.rules; fails for any other status.
  Future<void> resubmit(String uid);
}
