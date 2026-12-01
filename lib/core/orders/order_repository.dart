import '../models/models.dart';

abstract class OrderRepository {
  Future<Order?> get(String id);
  Stream<Order?> watch(String id);
  Stream<List<Order>> watchForCustomer(String customerId);
  Stream<List<Order>> watchForVendor(String vendorId);
  Future<void> create(Order order);

  /// Mock of the `updateOrderStatus` callable (real one lives in Cloud Functions).
  Future<void> updateStatus(String orderId, OrderStatus status, {String? by});
}
