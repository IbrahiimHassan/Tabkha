import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';

class FirestoreVendorRepository implements VendorRepository {
  FirestoreVendorRepository([FirebaseFirestore? db, FirebaseFunctions? functions])
    : _col = (db ?? FirebaseFirestore.instance).collection('vendors'),
      _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');
  final CollectionReference<Map<String, dynamic>> _col;
  final FirebaseFunctions _functions;

  Vendor? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? Vendor.fromMap(d.data()!) : null;
  List<Vendor> _list(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Vendor.fromMap(d.data())).toList();

  @override
  Future<Vendor?> get(String uid) async => _from(await _col.doc(uid).get());
  @override
  Stream<Vendor?> watch(String uid) => _col.doc(uid).snapshots().map(_from);
  @override
  Future<List<Vendor>> list({VerificationStatus? status}) async {
    final q = status == null
        ? _col
        : _col.where('verificationStatus', isEqualTo: status.value);
    return _list(await q.get());
  }

  @override
  Stream<List<Vendor>> watchVerified() =>
      _col.where('isVerified', isEqualTo: true).snapshots().map(_list);
  @override
  Stream<List<Vendor>> watchByStatus(VerificationStatus status) => _col
      .where('verificationStatus', isEqualTo: status.value)
      .snapshots()
      .map(_list);
  @override
  Future<void> create(Vendor vendor) =>
      _col.doc(vendor.uid).set(vendor.toMap());
  @override
  Future<void> update(Vendor vendor) =>
      _col.doc(vendor.uid).set(vendor.toMap());
  @override
  Future<void> setVerification(
    String uid,
    VerificationStatus status, {
    String? rejectionReason,
  }) => _col.doc(uid).update({
    'verificationStatus': status.value,
    'isVerified': status == VerificationStatus.verified,
    'rejectionReason': rejectionReason,
  });

  @override
  Future<void> resubmit(String uid) async {
    // The Function reads the caller's uid from the auth token; [uid] is only
    // part of the shared interface.
    await _functions.httpsCallable('resubmitApplication').call<void>();
  }
}
