import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../core/reviews/review_repository.dart';

/// `reviews`, doc id == order id. Read by signed-in users. Client writes
/// (once per delivered order, by the order's customer) arrive with AL-8.
class FirestoreReviewRepository implements ReviewRepository {
  FirestoreReviewRepository([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('reviews');
  final CollectionReference<Map<String, dynamic>> _col;

  Review? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? Review.fromMap({...d.data()!, 'id': d.id}) : null;

  /// Newest first. Sorted here, so no composite index is needed.
  List<Review> _list(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Review.fromMap({...d.data(), 'id': d.id})).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Query<Map<String, dynamic>> _forVendor(String vendorId) =>
      _col.where('vendorId', isEqualTo: vendorId);

  @override
  Future<Review?> get(String id) async => _from(await _col.doc(id).get());

  @override
  Stream<List<Review>> watchForVendor(String vendorId) =>
      _forVendor(vendorId).snapshots().map(_list);

  @override
  Future<List<Review>> listForVendor(String vendorId) async =>
      _list(await _forVendor(vendorId).get());

  @override
  Future<bool> existsForOrder(String orderId) async =>
      (await _col.doc(orderId).get()).exists;

  /// Once per order: the doc id is the order id, and the review is refused
  /// if one exists. firestore.rules check the customer, the delivered order
  /// and every field; createdAt is the server time.
  @override
  Future<void> create(Review review) {
    final ref = _col.doc(review.orderId);
    return _col.firestore.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) {
        throw StateError('This order was already reviewed');
      }
      tx.set(ref, {
        ...review.toMap(),
        'id': review.orderId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
