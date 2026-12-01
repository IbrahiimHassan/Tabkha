import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'vendor_repository.dart';

class MockVendorRepository implements VendorRepository {
  final _s = MemoryStore<Vendor>(SeedData.vendors, (e) => e.uid);

  @override
  Future<Vendor?> get(String uid) async => _s.get(uid);
  @override
  Stream<Vendor?> watch(String uid) => _s.watch(uid);
  @override
  Future<List<Vendor>> list({VerificationStatus? status}) async =>
      _s.all(status == null ? null : (v) => v.verificationStatus == status);
  @override
  Stream<List<Vendor>> watchVerified() => _s.watchAll((v) => v.isVerified);
  @override
  Stream<List<Vendor>> watchByStatus(VerificationStatus status) =>
      _s.watchAll((v) => v.verificationStatus == status);
  @override
  Future<void> create(Vendor vendor) async => _s.put(vendor);
  @override
  Future<void> update(Vendor vendor) async => _s.put(vendor);

  @override
  Future<void> setVerification(String uid, VerificationStatus status, {String? rejectionReason}) async {
    final v = _s.get(uid);
    if (v == null) return;
    _s.put(Vendor(
      uid: v.uid,
      kitchenName: v.kitchenName,
      bio: v.bio,
      address: v.address,
      geo: v.geo,
      verificationStatus: status,
      isVerified: status == VerificationStatus.verified,
      rejectionReason: rejectionReason,
      dailyCapacity: v.dailyCapacity,
      cutoffTime: v.cutoffTime,
    ));
  }
}
