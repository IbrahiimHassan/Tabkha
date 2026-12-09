import 'package:tabkha/core/models/checkout.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/features/checkout/checkout_repository.dart';
import 'package:tabkha/features/checkout/card_payment.dart';

/// Test double for controlled failures. App mock mode uses MockCheckoutRepository.
class FakeCheckoutRepository
    implements CheckoutRepository, CardCheckoutRepository {
  FakeCheckoutRepository(this.orders);
  final LocalOrderRepository orders;
  bool declineNextPayment = false;
  @override
  bool get isAvailable => true;

  @override
  Future<CardPaymentSession> prepareCardPayment(
    CheckoutReceipt request,
  ) async => CardPaymentSession(
    expiresAt: DateTime.now().add(const Duration(minutes: 10)),
  );

  @override
  Future<CheckoutReceipt> placeCardOrder(
    CheckoutReceipt request, {
    CardPaymentDetails? card,
    required CardAuthentication authenticate,
  }) => placeOrder(request);
  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt request) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (declineNextPayment) {
      declineNextPayment = false;
      throw const PaymentDeclinedException(
        'Nothing was charged. Your cart and checkout details are saved. Try again or choose cash.',
      );
    }
    final saved = await orders.getReceipt(request.order.id);
    if (saved != null) return saved;
    final receipt = CheckoutReceipt(
      order: request.order,
      kitchenName: request.kitchenName,
      draft: request.draft,
      quote: request.quote,
      paymentReference:
          request.draft.paymentMethod == CheckoutPaymentMethod.card
          ? 'test-payment-ref'
          : null,
    );
    await orders.saveCheckout(receipt);
    return receipt;
  }

  @override
  Future<CheckoutReceipt?> getReceipt(String orderId) =>
      orders.getReceipt(orderId);
}
