import 'package:cloud_functions/cloud_functions.dart';

import '../../features/orders/order_contact.dart';

/// Asks the `getOrderContact` Cloud Function, which only answers the customer
/// of an order the cook has accepted.
class FirebaseOrderContactSource implements OrderContactSource {
  FirebaseOrderContactSource({
    Future<Map<String, dynamic>> Function(String orderId)? call,
  }) : _call = call ?? _callFunction;

  final Future<Map<String, dynamic>> Function(String orderId) _call;

  static Future<Map<String, dynamic>> _callFunction(String orderId) async {
    final fn = FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('getOrderContact');
    final r = await fn.call<Object?>({'orderId': orderId});
    return Map<String, dynamic>.from(r.data as Map);
  }

  @override
  Future<CookContact> contactFor(String orderId) async {
    final r = await _call(orderId);
    return CookContact(
      phone: (r['phone'] ?? '') as String,
      kitchenName: (r['kitchenName'] ?? '') as String,
    );
  }
}
