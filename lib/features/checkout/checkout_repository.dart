import '../../core/models/checkout.dart';

abstract class CheckoutRepository {
  bool get isAvailable;
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt receipt);
  Future<CheckoutReceipt?> getReceipt(String orderId);
}

/// Marks local demo checkout, where no gateway or real payment is involved.
abstract interface class SimulatedCheckout {}

class PaymentDeclinedException implements Exception {
  const PaymentDeclinedException([this.message]);
  final String? message;
}

class UnavailableCheckoutRepository implements CheckoutRepository {
  const UnavailableCheckoutRepository();
  @override
  bool get isAvailable => false;
  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt receipt) =>
      Future.error(StateError('Checkout backend is not connected'));
  @override
  Future<CheckoutReceipt?> getReceipt(String orderId) async => null;
}
