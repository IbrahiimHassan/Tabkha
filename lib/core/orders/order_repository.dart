import '../models/models.dart';

abstract class OrderRepository {
  Future<Order?> get(String id);
  Stream<Order?> watch(String id);
  Stream<List<Order>> watchForCustomer(String customerId);
  Stream<List<Order>> watchForVendor(String vendorId);

  /// Local/mock insertion. Firebase orders are created through checkout instead.
  Future<void> create(Order order);

  /// Calls `updateOrderStatus` in Firebase mode; fails if the order has changed.
  /// [by] is used only in local mocks. The server derives the actor from auth.
  Future<void> updateStatus(
    String orderId,
    OrderStatus status, {
    required OrderStatus expectedStatus,
    String? by,
  });
}
