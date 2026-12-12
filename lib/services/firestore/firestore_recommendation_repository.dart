import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../core/recommendations/recommendation_repository.dart';

/// Cached `getRecommendations` output, one doc per customer. Written only by
/// the Cloud Function; the customer reads their own doc.
class FirestoreRecommendationRepository implements RecommendationRepository {
  FirestoreRecommendationRepository([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('recommendations');
  final CollectionReference<Map<String, dynamic>> _col;

  Recommendation? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? Recommendation.fromMap({...d.data()!, 'uid': d.id}) : null;

  @override
  Future<Recommendation?> get(String uid) async =>
      _from(await _col.doc(uid).get());

  @override
  Stream<Recommendation?> watch(String uid) =>
      _col.doc(uid).snapshots().map(_from);

  @override
  Future<void> save(Recommendation recommendation) async =>
      throw UnsupportedError(
        'recommendations are written by Cloud Functions only',
      );
}
