import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';

/// The one cross-owner write: an admin's decision on `vendors/{uid}`.
/// Exactly `verificationStatus` and `rejectionReason`. Ibrahim's
/// `onVendorStatusChange` trigger then sets `isVerified`, syncs every dish's
/// `vendorVerified` and notifies the cook, so neither is written here.
Map<String, Object?> verificationUpdate(
  VerificationStatus status, {
  String? reason,
}) => {
  'verificationStatus': status.value,
  'rejectionReason': status == VerificationStatus.rejected ? reason : null,
};

/// AL-3 suspend / reinstate: only `verificationStatus` changes. Any old
/// rejectionReason is left as it is; the trigger does the rest.
Map<String, Object?> statusOnlyUpdate(VerificationStatus status) => {
  'verificationStatus': status.value,
};

abstract class VerificationWriter {
  /// verificationStatus = 'verified', rejectionReason = null.
  Future<void> approve(String vendorId);

  /// verificationStatus = 'rejected', rejectionReason = [reason] (required).
  Future<void> reject(String vendorId, String reason);

  /// verificationStatus = 'suspended' (only that field).
  Future<void> suspend(String vendorId);

  /// verificationStatus = 'verified' (only that field), for a suspended cook.
  Future<void> reinstate(String vendorId);
}

/// Throws when [reason] is blank; returns it trimmed.
String requireReason(String reason) {
  final r = reason.trim();
  if (r.isEmpty) throw ArgumentError.value(reason, 'reason', 'is required');
  return r;
}

/// MOCK mode and tests: goes through the in-memory [VendorRepository], whose
/// setVerification also mirrors the trigger by updating isVerified.
class RepositoryVerificationWriter implements VerificationWriter {
  const RepositoryVerificationWriter(this.vendors);
  final VendorRepository vendors;

  @override
  Future<void> approve(String vendorId) =>
      vendors.setVerification(vendorId, VerificationStatus.verified);

  @override
  Future<void> reject(String vendorId, String reason) async =>
      vendors.setVerification(
        vendorId,
        VerificationStatus.rejected,
        rejectionReason: requireReason(reason),
      );

  @override
  Future<void> suspend(String vendorId) =>
      vendors.setVerification(vendorId, VerificationStatus.suspended);

  @override
  Future<void> reinstate(String vendorId) =>
      vendors.setVerification(vendorId, VerificationStatus.verified);
}
