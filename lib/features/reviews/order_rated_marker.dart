import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';

/// Moves an order from delivered to rated after its review is saved.
///
/// On Firestore this is the server's job: Islam's `updateOrderStatus`
/// refuses delivered -> rated on purpose ("rating belongs to the review
/// workflow"), and the onReviewCreated trigger in his functions does it. So
/// the app only does it in MOCK mode.
abstract class OrderRatedMarker {
  Future<void> markRated(Order order, String customerId);
}

/// Firestore: the server trigger marks the order; nothing to do here.
class ServerOrderRatedMarker implements OrderRatedMarker {
  const ServerOrderRatedMarker();
  @override
  Future<void> markRated(Order order, String customerId) async {}
}

/// MOCK mode: the in-memory orders accept the status change directly, as the
/// trigger would make it (status rated, history entry by the customer).
class LocalOrderRatedMarker implements OrderRatedMarker {
  const LocalOrderRatedMarker(this.orders);
  final OrderRepository orders;

  @override
  Future<void> markRated(Order order, String customerId) async {
    if (order.status != OrderStatus.delivered) return;
    await orders.updateStatus(
      order.id,
      OrderStatus.rated,
      expectedStatus: OrderStatus.delivered,
      by: customerId,
    );
  }
}
