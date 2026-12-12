import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/checkout/card_payment.dart';
import 'package:tabkha/features/checkout/checkout_controller.dart';
import 'package:tabkha/services/mock/mock_commerce.dart';

void main() {
  late LocalOrderRepository orders;
  late MockCommerce commerce;
  late CartController cart;
  late CheckoutController checkout;

  setUp(() async {
    orders = LocalOrderRepository();
    commerce = MockCommerce(
      orders: orders,
      vendors: MockVendorRepository(),
      dishes: MockDishRepository(),
      promos: MockPromoCodeRepository(),
    );
    await commerce.initialize();
    cart = CartController(
      storage: MemoryCartStorage(),
      initialCart: commerce.initialCart,
      promos: commerce.promos,
    );
    await cart.setCustomer(SeedData.customer1Id);
    checkout = CheckoutController(cart: cart, repository: commerce.checkout);
    checkout.update(deliveryMethod: DeliveryMethod.pickup);
  });
  tearDown(() {
    checkout.dispose();
    cart.dispose();
    orders.dispose();
  });

  test(
    'checkout is available and its cart belongs to the signed-in mock cook',
    () async {
      expect(checkout.isAvailable, isTrue);
      expect(checkout.isSimulated, isTrue);
      expect(cart.state.vendor!.uid, SeedData.verifiedCookId);
      expect(
        cart.state.items.every(
          (i) => i.dish.vendorId == SeedData.verifiedCookId,
        ),
        isTrue,
      );
      expect(
        (await commerce.vendors.get(SeedData.verifiedCookId))!.cutoffTime,
        '23:59',
      );
      expect(cart.state.subtotalCents, 18000);
    },
  );

  test('cash checkout saves a receipt, clears the cart, and appears in both order streams', () async {
    final receipt = await checkout.submit();
    expect(receipt, isNotNull);
    expect(receipt!.order.vendorId, SeedData.verifiedCookId);
    expect(receipt.order.customerId, SeedData.customer1Id);
    expect(receipt.order.status, OrderStatus.placed);
    expect(receipt.order.total, 180);
    expect(cart.state.isEmpty, isTrue);
    final cookOrders = await orders
        .watchForVendor(SeedData.verifiedCookId)
        .first;
    final customerOrders = await orders
        .watchForCustomer(SeedData.customer1Id)
        .first;
    expect(cookOrders.any((o) => o.id == receipt.order.id), isTrue);
    expect(customerOrders.any((o) => o.id == receipt.order.id), isTrue);
    expect(
      (await commerce.checkout.getReceipt(receipt.order.id))!.kitchenName,
      receipt.kitchenName,
    );
  });

  test(
    'demo card checkout never opens a gateway and never saves card entries',
    () async {
      checkout.update(paymentMethod: CheckoutPaymentMethod.card);
      await checkout.prepareCardPayment();
      expect(checkout.cardSession, isNotNull);
      var authenticated = false;
      final receipt = await checkout.submit(
        card: const CardPaymentDetails(
          number: '5123456789012346',
          holder: 'MOCK CUSTOMER',
          expiryMonth: '12',
          expiryYear: '30',
          cvv: '123',
        ),
        authenticate: (_) async {
          authenticated = true;
        },
      );
      expect(receipt!.order.paymentMethod, 'card');
      expect(receipt.paymentReference, startsWith('mock-payment-'));
      expect(authenticated, isFalse);
      expect(
        (await orders.getReceipt(receipt.order.id))!.detailsToMap().toString(),
        isNot(contains('5123456789012346')),
      );
      expect(
        receipt.order.toMap().toString(),
        isNot(contains('MOCK CUSTOMER')),
      );
    },
  );

  test(
    'mock promos and delivery feed consistent totals into the stored order',
    () async {
      expect(await cart.applyPromo('WELCOME10'), ApplyPromoResult.applied);
      checkout.update(
        deliveryMethod: DeliveryMethod.delivery,
        address: const CheckoutAddress(street: '10 Test Street'),
      );
      final receipt = (await checkout.submit())!;
      expect(receipt.quote.discountCents, 1800);
      expect(receipt.quote.deliveryFeeCents, 1500);
      expect(receipt.order.total, 177);
      expect(receipt.order.commission, 18);
    },
  );

  test(
    'unavailable kitchen rejects checkout and leaves the customer cart intact',
    () async {
      await commerce.vendors.setVerification(
        SeedData.verifiedCookId,
        VerificationStatus.suspended,
      );
      expect(await checkout.submit(), isNull);
      expect(cart.state.isEmpty, isFalse);
      expect(
        (await orders.watchForVendor(SeedData.verifiedCookId).first),
        hasLength(3),
      );
    },
  );

  test(
    'missing sample fixtures are seeded even when the order store is not empty',
    () async {
      final existingStore = LocalOrderRepository();
      addTearDown(existingStore.dispose);
      await existingStore.create(
        Order.fromMap({...SeedData.orders.first.toMap(), 'id': 'custom-order'}),
      );
      await existingStore.create(
        SeedData.orders.first.copyWith(status: OrderStatus.cancelled),
      );
      final fresh = MockCommerce(
        orders: existingStore,
        vendors: commerce.vendors,
        dishes: commerce.dishes,
        promos: commerce.promos,
      );
      await fresh.initialize();
      expect(
        (await existingStore.get('order_1'))!.status,
        OrderStatus.cancelled,
      );
      expect(await existingStore.get('order_2'), isNotNull);
      expect(await existingStore.get('order_3'), isNotNull);
      expect(await existingStore.get('custom-order'), isNotNull);
    },
  );

  test('reloading samples restores a placed order without deleting customer-created orders', () async {
    final receipt = (await checkout.submit())!;
    await orders.updateStatus(
      'order_1',
      OrderStatus.cancelled,
      expectedStatus: OrderStatus.placed,
      by: SeedData.customer1Id,
    );
    await commerce.reloadSamples();
    expect((await orders.get('order_1'))!.status, OrderStatus.placed);
    expect(await orders.get(receipt.order.id), isNotNull);
  });

  test('old Firebase fixture carts are repaired without replacing empty or valid mock carts', () async {
    final storage = MemoryCartStorage();
    await storage.write('legacy', demoCart.toMap());
    await storage.write('empty', const <String, dynamic>{
      'items': [],
      'vendor': null,
    });
    await storage.write('valid', commerce.initialCart.toMap());
    final beforeValid = await storage.read('valid');
    final fresh = MockCommerce(
      orders: orders,
      vendors: commerce.vendors,
      dishes: commerce.dishes,
      promos: commerce.promos,
    );
    await fresh.initialize(
      carts: storage,
      customerIds: ['legacy', 'empty', 'valid'],
    );
    expect(
      (await storage.read('legacy'))!['vendor']['uid'],
      SeedData.verifiedCookId,
    );
    expect((await storage.read('empty'))!['items'], isEmpty);
    expect(await storage.read('valid'), beforeValid);
  });
}
