import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../features/discovery/home_filter.dart';
import '../../features/discovery/kitchen_source.dart';

/// Reads `vendors/{id}` for a customer. firestore.rules only let customers
/// read verified kitchens, so a missing or unverified one comes back as
/// permission-denied: both mean "kitchen unavailable", not an error.
class FirestoreKitchenSource implements KitchenSource {
  FirestoreKitchenSource([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('vendors');
  final CollectionReference<Map<String, dynamic>> _col;

  @override
  Future<Vendor?> fetch(String vendorId) async {
    try {
      final d = await _col.doc(vendorId).get();
      if (!d.exists) return null;
      final v = Vendor.fromMap(d.data()!);
      return CookFeed.isListable(v) ? v : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }
}
