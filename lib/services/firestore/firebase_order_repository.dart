import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart';

import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';

/// Live order reads; all production writes belong to Cloud Functions.
class FirebaseOrderRepository implements OrderRepository {
  FirebaseOrderRepository({this.db, this.callFunction});

  final FirebaseFirestore? db;
  final Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)?
  callFunction;
  late final _orders = (db ?? FirebaseFirestore.instance).collection('orders');
  late final _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');

  Order? _from(DocumentSnapshot<Map<String, dynamic>> doc) =>
      doc.exists ? Order.fromMap({...doc.data()!, 'id': doc.id}) : null;

  List<Order> _list(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      snapshot.docs.map((doc) => _from(doc)!).toList()..sort((a, b) {
        final date = b.createdAt.compareTo(a.createdAt);
        return date == 0 ? a.id.compareTo(b.id) : date;
      });

  @override
  Future<Order?> get(String id) async => _from(await _orders.doc(id).get());

  @override
  Stream<Order?> watch(String id) => _orders.doc(id).snapshots().map(_from);

  @override
  Stream<List<Order>> watchForCustomer(String customerId) =>
      _orders.where('customerId', isEqualTo: customerId).snapshots().map(_list);

  @override
  Stream<List<Order>> watchForVendor(String vendorId) =>
      _orders.where('vendorId', isEqualTo: vendorId).snapshots().map(_list);

  @override
  Future<void> create(Order order) async {
    throw UnsupportedError(
      'Orders are created by the checkout Cloud Functions.',
    );
  }

  @override
  Future<void> updateStatus(
    String orderId,
    OrderStatus status, {
    required OrderStatus expectedStatus,
    String? by,
  }) async {
    // `by` is only for local mocks. The callable uses Firebase Authentication.
    final data = {
      'orderId': orderId,
      'status': status.value,
      'expectedStatus': expectedStatus.value,
    };
    if (callFunction != null) {
      await callFunction!('updateOrderStatus', data);
    } else {
      await _functions.httpsCallable('updateOrderStatus').call<dynamic>(data);
    }
  }
}
