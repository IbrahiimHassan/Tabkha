import '../../support/fake_checkout_repository.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/checkout.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/checkout/checkout_controller.dart';
import 'package:tabkha/services/firestore/firebase_checkout_repository.dart';

Future<CheckoutReceipt> request() async {
  final cart = CartController(
    storage: MemoryCartStorage(),
    promos: MockPromoCodeRepository(),
    initialCart: demoCart,
  );
  await cart.setCustomer('cust_1');
  final orders = LocalOrderRepository();
  final checkout = CheckoutController(
    cart: cart,
    repository: FakeCheckoutRepository(orders),
  );
  checkout.update(
    address: const CheckoutAddress(street: 'Nasr City, Street 9, Building 12'),
  );
  checkout.update(paymentMethod: CheckoutPaymentMethod.card);
  final receipt = (await checkout.submit())!;
  checkout.dispose();
  cart.dispose();
  orders.dispose();
  return receipt;
}

Map<String, dynamic> confirmed(CheckoutReceipt receipt) => {
  'orderId': 'server_quote',
  'order': {
    ...receipt.order.toMap(),
    'id': 'server_quote',
    'createdAt': receipt.order.createdAt.toIso8601String(),
    'updatedAt': receipt.order.updatedAt.toIso8601String(),
    'statusHistory': [
      for (final entry in receipt.order.statusHistory)
        {...entry.toMap(), 'at': entry.at.toIso8601String()},
    ],
  },
  'details': receipt.detailsToMap(),
};

void main() {
  test(
    'SDK success waits for authoritative receipt, then caches server order',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      var statuses = 0;
      var payments = 0;
      final api = FirebaseCheckoutRepository(
        cache: cache,
        currentUserId: () => 'cust_1',
        wait: (_) async {},
        openPayment: (public, secret) async {
          payments++;
          expect(secret, 'client-fixture');
          return 'successful';
        },
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') {
            expect(data.containsKey('amount'), false);
            return {
              'quoteId': 'server_quote',
              'totalCents': input.quote.totalCents,
              'subtotalCents': input.quote.subtotalCents,
              'discountCents': input.quote.discountCents,
            };
          }
          if (name == 'createPaymobIntention') {
            return {
              'publicKey': 'test-public',
              'clientSecret': 'client-fixture',
            };
          }
          statuses++;
          return statuses < 4 ? {'orderId': null} : confirmed(input);
        },
      );
      final result = await api.placeOrder(input);
      expect(result.order.id, 'server_quote');
      expect(payments, 1);
      expect(statuses, 4);
      expect((await cache.get('server_quote'))!.total, input.order.total);
    },
  );

  test(
    'pending verification never creates receipt and retry does not reopen SDK',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      var payments = 0;
      final api = FirebaseCheckoutRepository(
        cache: cache,
        currentUserId: () => 'cust_1',
        wait: (_) async {},
        openPayment: (_, _) async {
          payments++;
          return 'successful';
        },
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') {
            return {
              'quoteId': 'server_quote',
              'totalCents': input.quote.totalCents,
              'subtotalCents': input.quote.subtotalCents,
              'discountCents': input.quote.discountCents,
            };
          }
          if (name == 'createPaymobIntention') {
            return {'publicKey': 'public', 'clientSecret': 'client'};
          }
          return {'orderId': null};
        },
      );
      await expectLater(api.placeOrder(input), throwsStateError);
      await expectLater(api.placeOrder(input), throwsStateError);
      expect(payments, 1);
      expect(await cache.get('server_quote'), isNull);
    },
  );

  test('changed server amount blocks SDK before payment', () async {
    final input = await request();
    final cache = LocalOrderRepository();
    addTearDown(cache.dispose);
    final api = FirebaseCheckoutRepository(
      cache: cache,
      currentUserId: () => 'cust_1',
      openPayment: (_, _) async => throw StateError('SDK must not open'),
      callFunction: (_, _) async => {'quoteId': 'q', 'totalCents': 1},
    );
    await expectLater(api.placeOrder(input), throwsStateError);
  });
}
