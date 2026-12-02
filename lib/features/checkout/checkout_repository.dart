import '../../core/models/checkout.dart';
import '../../core/orders/local_order_repository.dart';

abstract class CheckoutRepository {
  bool get isPreview;
  bool get isAvailable;
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt receipt);
  Future<CheckoutReceipt?> getReceipt(String orderId);
}

/// UI preview only. A future Firebase implementation will quote and submit
/// through deployed Functions and verify Paymob's backend callback.
class PreviewCheckoutRepository implements CheckoutRepository {
  PreviewCheckoutRepository(this.orders);
  final LocalOrderRepository orders;

  @override
  bool get isPreview => true;
  @override
  bool get isAvailable => true;

  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt receipt) async {
    final existing = await orders.getReceipt(receipt.order.id);
    if (existing != null) return existing;
    await orders.saveCheckout(receipt);
    return receipt;
  }

  @override
  Future<CheckoutReceipt?> getReceipt(String orderId) =>
      orders.getReceipt(orderId);
}

class UnavailableCheckoutRepository implements CheckoutRepository {
  const UnavailableCheckoutRepository();
  @override
  bool get isPreview => false;
  @override
  bool get isAvailable => false;
  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt receipt) =>
      Future.error(StateError('Checkout backend is not connected'));
  @override
  Future<CheckoutReceipt?> getReceipt(String orderId) async => null;
}
