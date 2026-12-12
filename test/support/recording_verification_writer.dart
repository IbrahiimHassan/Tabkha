import 'package:tabkha/core/vendors/vendor_repository.dart';
import 'package:tabkha/features/admin/verification_writer.dart';

/// Records every decision, then applies it to the in-memory vendors.
class RecordingVerificationWriter implements VerificationWriter {
  RecordingVerificationWriter(VendorRepository vendors)
    : _inner = RepositoryVerificationWriter(vendors);
  final RepositoryVerificationWriter _inner;
  final calls = <(String, String, String?)>[];
  bool fail = false;

  @override
  Future<void> approve(String vendorId) async {
    calls.add(('approve', vendorId, null));
    if (fail) throw StateError('offline');
    await _inner.approve(vendorId);
  }

  @override
  Future<void> reject(String vendorId, String reason) async {
    calls.add(('reject', vendorId, reason));
    if (fail) throw StateError('offline');
    await _inner.reject(vendorId, reason);
  }

  @override
  Future<void> suspend(String vendorId) async {
    calls.add(('suspend', vendorId, null));
    if (fail) throw StateError('offline');
    await _inner.suspend(vendorId);
  }

  @override
  Future<void> reinstate(String vendorId) async {
    calls.add(('reinstate', vendorId, null));
    if (fail) throw StateError('offline');
    await _inner.reinstate(vendorId);
  }
}
