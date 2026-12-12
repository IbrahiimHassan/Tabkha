import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../core/vendor_stats/vendor_stats_repository.dart';

/// `vendorStats` is written only by Cloud Functions (rating aggregates and
/// `summarizeReviews`); clients read it.
class FirestoreVendorStatsRepository implements VendorStatsRepository {
  FirestoreVendorStatsRepository([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('vendorStats');
  final CollectionReference<Map<String, dynamic>> _col;

  VendorStats? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? VendorStats.fromMap({...d.data()!, 'vendorId': d.id}) : null;

  @override
  Future<VendorStats?> get(String vendorId) async =>
      _from(await _col.doc(vendorId).get());

  @override
  Stream<VendorStats?> watch(String vendorId) =>
      _col.doc(vendorId).snapshots().map(_from);

  @override
  Future<void> upsert(VendorStats stats) async =>
      throw UnsupportedError('vendorStats is written by Cloud Functions only');
}
