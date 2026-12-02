import '../../support/fake_checkout_repository.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:tabkha/core/models/checkout.dart';
import 'package:tabkha/core/models/enums.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/checkout/checkout_controller.dart';
import 'package:tabkha/features/checkout/checkout_repository.dart';

Future<(CartController, CheckoutController, LocalOrderRepository)> setup({
  LocalOrderRepository? orders,
  CheckoutRepository? repository,
}) async {
  final cart = CartController(
    storage: MemoryCartStorage(),
    promos: MockPromoCodeRepository(),
    initialCart: demoCart,
  );
  await cart.setCustomer('cust_1');
  final store = orders ?? LocalOrderRepository();
  final checkout = CheckoutController(
    cart: cart,
    repository: repository ?? FakeCheckoutRepository(store),
  );
  checkout.update(
    address: const CheckoutAddress(
      street: 'Nasr City, Street 9, Building 12',
      details: 'Floor 3, Apt 6 · Ring bell',
    ),
  );
  addTearDown(checkout.dispose);
  addTearDown(cart.dispose);
  addTearDown(store.dispose);
  return (cart, checkout, store);
}

class _LostResponseRepository extends FakeCheckoutRepository {
  _LostResponseRepository(super.orders);
  bool first = true;
  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt receipt) async {
    final saved = await super.placeOrder(receipt);
    if (first) {
      first = false;
      throw const FileSystemException('lost response');
    }
    return saved;
  }
}

void main() {
  test(
    'delivery and pickup totals preserve quantity, discount and commission',
    () async {
      final (cart, checkout, _) = await setup();
      expect(checkout.quote.subtotalCents, 25500);
      expect(checkout.quote.discountCents, 2550);
      expect(checkout.quote.totalCents, 24450);
      expect(checkout.quote.commissionCents, 2550);
      checkout.update(deliveryMethod: DeliveryMethod.pickup);
      expect(checkout.quote.totalCents, 22950);
      await cart.setQuantity('stitch_rice_pudding', 1);
      expect(checkout.quote.totalCents, 15750);
    },
  );

  test(
    'save completes before cart clears, with one order despite repeated taps',
    () async {
      final (cart, checkout, orders) = await setup();
      final first = checkout.submit();
      expect(await checkout.submit(), isNull);
      final result = await first;
      expect(result, isNotNull);
      expect(cart.state.isEmpty, isTrue);
      expect((await orders.watchForCustomer('cust_1').first).length, 1);
      expect(result!.order.total, 244.5);
      expect(result.order.status, OrderStatus.placed);
      expect(result.order.statusHistory.single.status, OrderStatus.placed);
      expect(result.draft.address!.street, contains('Nasr City'));
    },
  );

  test(
    'declined card preserves cart and draft, retry creates one approved order',
    () async {
      final (cart, checkout, orders) = await setup();
      checkout.update(
        paymentMethod: CheckoutPaymentMethod.card,
        address: const CheckoutAddress(street: '10 Test Street, Cairo'),
      );
      (checkout.repository as FakeCheckoutRepository).declineNextPayment = true;
      expect(await checkout.submit(), isNull);
      expect(checkout.error, CheckoutError.paymentDeclined);
      expect(cart.state.items, hasLength(2));
      expect(await orders.watchForCustomer('cust_1').first, isEmpty);
      final result = await checkout.submit();
      expect(result!.order.paymentMethod, 'card');
      expect(result.paymentReference, 'test-payment-ref');
      expect(result.draft.address!.street, '10 Test Street, Cairo');
      expect(cart.state.isEmpty, isTrue);
    },
  );

  test('retry after a lost save response reuses the order reference', () async {
    final orders = LocalOrderRepository();
    final (cart, checkout, _) = await setup(
      orders: orders,
      repository: _LostResponseRepository(orders),
    );
    expect(await checkout.submit(), isNull);
    expect(checkout.error, CheckoutError.saveFailed);
    expect(cart.state.isEmpty, isFalse);
    final receipt = await checkout.submit();
    final saved = await orders.watchForCustomer('cust_1').first;
    expect(saved, hasLength(1));
    expect(saved.single.id, receipt!.order.id);
    expect(cart.state.isEmpty, isTrue);
  });

  test(
    'account switch cancels a submission and restricts receipt access',
    () async {
      final (cart, checkout, orders) = await setup();
      final pending = checkout.submit();
      await cart.setCustomer('cust_2');
      expect(await pending, isNull);
      expect(await orders.watchForCustomer('cust_1').first, isEmpty);
      await cart.setCustomer('cust_1');
      expect(checkout.draft.address, isNull);
      checkout.update(deliveryMethod: DeliveryMethod.pickup);
      final receipt = await checkout.submit();
      expect(receipt, isNotNull);
      await cart.setCustomer('cust_2');
      expect(await checkout.getReceipt(receipt!.order.id), isNull);
      expect(checkout.receipt, isNull);
    },
  );

  test('unconfigured checkout cannot create an order', () async {
    final (cart, checkout, orders) = await setup(
      repository: const UnavailableCheckoutRepository(),
    );
    expect(await checkout.submit(), isNull);
    expect(checkout.error, CheckoutError.unavailable);
    expect(cart.state.isEmpty, isFalse);
    expect(await orders.watchForCustomer('cust_1').first, isEmpty);
  });

  test(
    'Hive restores orders and checkout details, with status stream updates',
    () async {
      final temp = await Directory.systemTemp.createTemp('tabkha-checkout-');
      Hive.init(temp.path);
      final box = await Hive.openBox<dynamic>('orders');
      final orders = LocalOrderRepository(box: box);
      final (_, checkout, _) = await setup(orders: orders);
      checkout.update(
        deliveryMethod: DeliveryMethod.pickup,
        scheduledFor: DateTime(2027, 1, 1, 18, 30),
      );
      final receipt = (await checkout.submit())!;
      await box.close();
      final reopened = await Hive.openBox<dynamic>('orders');
      final restored = LocalOrderRepository(box: reopened);
      final record = await restored.getReceipt(receipt.order.id);
      expect(
        record!.order.createdAt.millisecondsSinceEpoch,
        receipt.order.createdAt.millisecondsSinceEpoch,
      );
      expect(
        record.order.statusHistory.single.at.millisecondsSinceEpoch,
        receipt.order.createdAt.millisecondsSinceEpoch,
      );
      expect(record.draft.scheduledFor, DateTime(2027, 1, 1, 18, 30));
      expect(record.quote.deliveryFeeCents, 0);
      final update = restored
          .watch(receipt.order.id)
          .firstWhere((o) => o!.status == OrderStatus.accepted);
      await restored.updateStatus(
        receipt.order.id,
        OrderStatus.accepted,
        by: receipt.order.vendorId,
      );
      expect((await update)!.statusHistory, hasLength(2));
      expect(
        (await restored.getReceipt(receipt.order.id))!.draft.address!.street,
        contains('Nasr City'),
      );
      expect(await restored.watchForCustomer('cust_2').first, isEmpty);
      restored.dispose();
      await reopened.close();
      await temp.delete(recursive: true);
    },
  );
}
