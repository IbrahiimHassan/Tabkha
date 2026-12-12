import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../features/admin/verification_writer.dart';

/// Admin decision on `vendors/{uid}`: updates exactly verificationStatus and
/// rejectionReason (firestore.rules allow an admin to change any field but
/// uid). Not FirestoreVendorRepository.setVerification, which also writes
/// isVerified: that belongs to the onVendorStatusChange trigger.
class FirestoreVerificationWriter implements VerificationWriter {
  FirestoreVerificationWriter([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('vendors');
  final CollectionReference<Map<String, dynamic>> _col;

  @override
  Future<void> approve(String vendorId) => _col
      .doc(vendorId)
      .update(verificationUpdate(VerificationStatus.verified));

  @override
  Future<void> reject(String vendorId, String reason) async => _col
      .doc(vendorId)
      .update(
        verificationUpdate(
          VerificationStatus.rejected,
          reason: requireReason(reason),
        ),
      );

  @override
  Future<void> suspend(String vendorId) => _col
      .doc(vendorId)
      .update(statusOnlyUpdate(VerificationStatus.suspended));

  @override
  Future<void> reinstate(String vendorId) => _col
      .doc(vendorId)
      .update(statusOnlyUpdate(VerificationStatus.verified));
}
