import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../core/models/subscription.dart';
import '../../core/subscriptions/subscription_repository.dart';

class FirestoreSubscriptionRepository implements SubscriptionRepository {
  FirestoreSubscriptionRepository([
    FirebaseFirestore? db,
    FirebaseFunctions? functions,
  ]) : _collection = (db ?? FirebaseFirestore.instance).collection(
         'subscriptions',
       ),
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final CollectionReference<Map<String, dynamic>> _collection;
  final FirebaseFunctions _functions;

  Subscription? _decode(DocumentSnapshot<Map<String, dynamic>> doc) =>
      doc.exists
      ? Subscription.fromMap({...doc.data()!, 'vendorId': doc.id})
      : null;

  @override
  Future<Subscription?> get(String vendorId) async =>
      _decode(await _collection.doc(vendorId).get());

  @override
  Stream<Subscription?> watch(String vendorId) =>
      _collection.doc(vendorId).snapshots().map(_decode);

  @override
  Future<void> upsert(Subscription subscription) async {
    if (subscription.status != 'simulated' ||
        subscription.renewsAt != null ||
        !{'free', 'premium'}.contains(subscription.plan)) {
      throw ArgumentError('Only simulated plan changes are available.');
    }
    // The server takes the owner from authentication, never from client data.
    await _functions.httpsCallable('setSimulatedPlan').call<void>({
      'plan': subscription.plan,
      'vendorId': subscription.vendorId,
    });
  }
}
