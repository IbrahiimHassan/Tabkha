import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/orders/local_order_repository.dart';
import '../../core/promo_codes/promo_code_repository.dart';
import '../../core/vendors/vendor_repository.dart';
import '../../features/checkout/card_payment.dart';
import '../../features/checkout/checkout_repository.dart';

/// Local development only. Shares the order store used by tracking and cooks.
class MockCheckoutRepository
    implements CheckoutRepository, CardCheckoutRepository, SimulatedCheckout {
  MockCheckoutRepository({
    required this.orders,
    required this.vendors,
    required this.dishes,
    required this.promos,
  });
  final LocalOrderRepository orders;
  final VendorRepository vendors;
  final DishRepository dishes;
  final PromoCodeRepository promos;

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
  }) async {
    if (card == null) throw const CardPaymentUnavailable();
    return placeOrder(request);
  }

  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt request) async {
    final previous = await orders.getReceipt(request.order.id);
    if (previous != null) {
      if (previous.order.customerId != request.order.customerId ||
          previous.order.vendorId != request.order.vendorId) {
        throw StateError(
          'This checkout belongs to another account or kitchen.',
        );
      }
      return previous;
    }
    final vendor = await vendors.get(request.order.vendorId);
    if (vendor == null ||
        !vendor.isVerified ||
        vendor.verificationStatus != VerificationStatus.verified) {
      throw StateError(
        'This kitchen is unavailable. Reload the mock test cart.',
      );
    }
    if (request.order.items.isEmpty || request.order.customerId.isEmpty) {
      throw StateError('Add a dish to your cart before checkout.');
    }
    if (request.draft.deliveryMethod == DeliveryMethod.delivery &&
        (request.draft.address?.street.trim().isEmpty ?? true)) {
      throw StateError('Enter a delivery address.');
    }
    final items = <OrderItem>[];
    var subtotalCents = 0;
    for (final item in request.order.items) {
      final dish = await dishes.get(item.dishId);
      if (dish == null ||
          dish.vendorId != vendor.uid ||
          !dish.isAvailable ||
          !dish.vendorVerified ||
          item.quantity < 1 ||
          item.quantity > 99) {
        throw StateError('A dish is unavailable. Reload the mock test cart.');
      }
      final cents = (dish.price * 100).round();
      subtotalCents += cents * item.quantity;
      items.add(
        OrderItem(
          dishId: dish.id,
          name: dish.titleEn,
          price: cents / 100,
          quantity: item.quantity,
        ),
      );
    }
    var discountCents = 0;
    if (request.order.promoCode != null) {
      final promo = await promos.get(request.order.promoCode!);
      if (promo == null || !promo.active || promo.usedCount >= promo.maxUses) {
        throw StateError('This promo code is unavailable.');
      }
      discountCents = (subtotalCents * promo.percent / 100).round();
    }
    final quote = CheckoutQuote(
      subtotalCents: subtotalCents,
      discountCents: discountCents,
      deliveryFeeCents: request.draft.deliveryMethod == DeliveryMethod.delivery
          ? 1500
          : 0,
    );
    final now = DateTime.now();
    final receipt = CheckoutReceipt(
      order: Order(
        id: request.order.id,
        customerId: request.order.customerId,
        vendorId: vendor.uid,
        items: items,
        subtotal: quote.subtotalCents / 100,
        commission: quote.commissionCents / 100,
        total: quote.totalCents / 100,
        promoCode: request.order.promoCode,
        paymentMethod: request.draft.paymentMethod.name,
        deliveryType: request.draft.deliveryMethod.name,
        status: OrderStatus.placed,
        statusHistory: [
          StatusEntry(
            status: OrderStatus.placed,
            at: now,
            by: request.order.customerId,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      ),
      kitchenName: vendor.kitchenName,
      draft: request.draft,
      quote: quote,
      paymentReference:
          request.draft.paymentMethod == CheckoutPaymentMethod.card
          ? 'mock-payment-${request.order.id}'
          : null,
    );
    await orders.saveCheckout(receipt);
    return receipt;
  }

  @override
  Future<CheckoutReceipt?> getReceipt(String orderId) =>
      orders.getReceipt(orderId);
}
