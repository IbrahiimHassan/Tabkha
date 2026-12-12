import '../../support/fake_checkout_repository.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/features/checkout/card_payment.dart';
import 'package:tabkha/features/checkout/checkout_repository.dart';
import 'package:tabkha/services/payments/paymob_card_gateway.dart';
import 'package:tabkha/core/models/checkout.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/checkout/checkout_controller.dart';
import 'package:tabkha/services/firestore/firebase_checkout_repository.dart';

Future<CheckoutReceipt> request({
  CheckoutPaymentMethod paymentMethod = CheckoutPaymentMethod.card,
}) async {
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
  checkout.update(paymentMethod: paymentMethod);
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

const card = CardPaymentDetails(
  number: '5123456789012346',
  holder: 'Sara Ali',
  expiryMonth: '12',
  expiryYear: '30',
  cvv: '123',
);

class _Gateway extends PaymobCardGateway {
  int preparations = 0;
  int payments = 0;
  CardPaymentResponse result = const CardPaymentResponse(
    CardPaymentOutcome.pending,
  );
  void Function()? onPay;
  @override
  Future<PaymobCardSession> prepare({
    required String publicKey,
    required String clientSecret,
    required int totalCents,
  }) async {
    preparations++;
    expect(publicKey, 'egy_pk_test_fixture');
    expect(clientSecret, 'client-fixture');
    expect(totalCents, greaterThan(0));
    return const PaymobCardSession('payment-token');
  }

  @override
  Future<CardPaymentResponse> pay(
    PaymobCardSession session,
    CardPaymentDetails details,
  ) async {
    payments++;
    expect(session.paymentToken, 'payment-token');
    expect(details.number, card.number);
    onPay?.call();
    return result;
  }
}

Map<String, dynamic> quoteFor(CheckoutReceipt input) => {
  'quoteId': 'server_quote',
  'expiresAt': DateTime.now()
      .add(const Duration(minutes: 10))
      .toIso8601String(),
  'totalCents': input.quote.totalCents,
  'subtotalCents': input.quote.subtotalCents,
  'discountCents': input.quote.discountCents,
  'deliveryFeeCents': input.quote.deliveryFeeCents,
};

void main() {
  test(
    'cash orders still use the existing cash Function without a card session',
    () async {
      final input = await request(paymentMethod: CheckoutPaymentMethod.cash);
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      final gateway = _Gateway();
      var placed = false;
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => 'cust_1',
        wait: (_) async {},
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') return quoteFor(input);
          expect(name, isNot('createPaymobIntention'));
          if (name == 'placeCashOrder') {
            placed = true;
            return {'orderId': 'server_quote'};
          }
          return placed ? confirmed(input) : {'orderId': null};
        },
      );
      expect((await api.placeOrder(input)).order.paymentMethod, 'cash');
      expect(gateway.preparations, 0);
      expect(gateway.payments, 0);
    },
  );

  test(
    'payments requiring review cannot prepare or submit another card',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      final gateway = _Gateway();
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => 'cust_1',
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') return quoteFor(input);
          expect(name, 'getCheckoutStatus');
          return {'orderId': null, 'paymentStatus': 'requires_review'};
        },
      );
      await expectLater(
        api.prepareCardPayment(input),
        throwsA(isA<PaymentReviewRequired>()),
      );
      await expectLater(
        api.placeCardOrder(input, card: card, authenticate: (_) async {}),
        throwsA(isA<PaymentReviewRequired>()),
      );
      expect(gateway.payments, 0);
      expect(gateway.preparations, 0);
    },
  );
  test(
    'prepares the session before card entry; card data never reaches Functions',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      final gateway = _Gateway();
      var statuses = 0;
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => 'cust_1',
        wait: (_) async {},
        callFunction: (name, data) async {
          expect(data.keys, isNot(contains('source')));
          expect(data.keys, isNot(contains('cvn')));
          expect(data.values, isNot(contains(card.number)));
          if (name == 'quoteCheckout') {
            expect(data.containsKey('amount'), false);
            return quoteFor(input);
          }
          if (name == 'createPaymobIntention') {
            expect(data, {'quoteId': 'server_quote'});
            return {
              'publicKey': 'egy_pk_test_fixture',
              'clientSecret': 'client-fixture',
            };
          }
          return ++statuses < 4 ? {'orderId': null} : confirmed(input);
        },
      );
      final session = await api.prepareCardPayment(input);
      expect(session.isExpired, false);
      expect(gateway.preparations, 1);
      expect(gateway.payments, 0);
      expect(await cache.get('server_quote'), isNull);
      final result = await api.placeCardOrder(
        input,
        card: card,
        authenticate: (_) async {},
      );
      expect(result.order.id, 'server_quote');
      expect(gateway.payments, 1);
      expect(statuses, 4);
      expect((await cache.get('server_quote'))!.total, input.order.total);
    },
  );

  test(
    'pending confirmation and repeated checks never submit the card twice',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      final gateway = _Gateway();
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => 'cust_1',
        wait: (_) async {},
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') return quoteFor(input);
          if (name == 'createPaymobIntention') {
            return {
              'publicKey': 'egy_pk_test_fixture',
              'clientSecret': 'client-fixture',
            };
          }
          return {'orderId': null};
        },
      );
      await api.prepareCardPayment(input);
      await expectLater(
        api.placeCardOrder(input, card: card, authenticate: (_) async {}),
        throwsA(isA<PaymentConfirmationPending>()),
      );
      expect((await api.prepareCardPayment(input)).confirmationPending, true);
      await expectLater(
        api.placeCardOrder(input, authenticate: (_) async {}),
        throwsA(isA<PaymentConfirmationPending>()),
      );
      expect(gateway.payments, 1);
      expect(await cache.get('server_quote'), isNull);
    },
  );

  test(
    'a failed status call after submission keeps retries on the same payment',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      final gateway = _Gateway();
      var failed = false;
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => 'cust_1',
        wait: (_) async {},
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') return quoteFor(input);
          if (name == 'createPaymobIntention') {
            return {
              'publicKey': 'egy_pk_test_fixture',
              'clientSecret': 'client-fixture',
            };
          }
          if (gateway.payments > 0 && !failed) {
            failed = true;
            throw StateError('Connection lost');
          }
          return gateway.payments > 0 ? confirmed(input) : {'orderId': null};
        },
      );
      await api.prepareCardPayment(input);
      await expectLater(
        api.placeCardOrder(input, card: card, authenticate: (_) async {}),
        throwsA(isA<PaymentConfirmationPending>()),
      );
      final receipt = await api.placeCardOrder(
        input,
        authenticate: (_) async {},
      );
      expect(receipt.order.id, 'server_quote');
      expect(gateway.payments, 1);
    },
  );

  test(
    'changed server amount prevents card preparation and submission',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      final gateway = _Gateway();
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => 'cust_1',
        callFunction: (_, _) async => {...quoteFor(input), 'totalCents': 1},
      );
      await expectLater(api.prepareCardPayment(input), throwsStateError);
      expect(gateway.preparations, 0);
      expect(gateway.payments, 0);
    },
  );

  test('bank authentication returns to backend confirmation, including cancellation', () async {
    final input = await request();
    final cache = LocalOrderRepository();
    addTearDown(cache.dispose);
    final gateway = _Gateway()
      ..result = CardPaymentResponse(
        CardPaymentOutcome.authenticationRequired,
        challengeUrl: Uri.parse('https://bank.example/3ds'),
      );
    var returned = false;
    final api = FirebaseCheckoutRepository(
      cache: cache,
      cardGateway: gateway,
      currentUserId: () => 'cust_1',
      wait: (_) async {},
      callFunction: (name, data) async {
        if (name == 'quoteCheckout') return quoteFor(input);
        if (name == 'createPaymobIntention') {
          return {
            'publicKey': 'egy_pk_test_fixture',
            'clientSecret': 'client-fixture',
          };
        }
        return returned ? confirmed(input) : {'orderId': null};
      },
    );
    await api.prepareCardPayment(input);
    final result = await api.placeCardOrder(
      input,
      card: card,
      authenticate: (url) async {
        expect(url.host, 'bank.example');
        returned = true;
        throw StateError('Authentication view closed');
      },
    );
    expect(result.order.id, 'server_quote');
    expect(gateway.payments, 1);
  });

  test(
    'an account change after card submission cannot reveal or cache a receipt',
    () async {
      final input = await request();
      final cache = LocalOrderRepository();
      addTearDown(cache.dispose);
      var uid = 'cust_1';
      final gateway = _Gateway()..onPay = () => uid = 'cust_2';
      final api = FirebaseCheckoutRepository(
        cache: cache,
        cardGateway: gateway,
        currentUserId: () => uid,
        callFunction: (name, data) async {
          if (name == 'quoteCheckout') return quoteFor(input);
          if (name == 'createPaymobIntention') {
            return {
              'publicKey': 'egy_pk_test_fixture',
              'clientSecret': 'client-fixture',
            };
          }
          return {'orderId': null};
        },
      );
      await api.prepareCardPayment(input);
      await expectLater(
        api.placeCardOrder(input, card: card, authenticate: (_) async {}),
        throwsStateError,
      );
      expect(await cache.get('server_quote'), isNull);
    },
  );

  test('a definitive decline preserves the cart path and permits a new preparation', () async {
    final input = await request();
    final cache = LocalOrderRepository();
    addTearDown(cache.dispose);
    final gateway = _Gateway()
      ..result = const CardPaymentResponse(CardPaymentOutcome.declined);
    final api = FirebaseCheckoutRepository(
      cache: cache,
      cardGateway: gateway,
      currentUserId: () => 'cust_1',
      callFunction: (name, data) async {
        if (name == 'quoteCheckout') return quoteFor(input);
        if (name == 'createPaymobIntention') {
          return {
            'publicKey': 'egy_pk_test_fixture',
            'clientSecret': 'client-fixture',
          };
        }
        return {'orderId': null};
      },
    );
    await api.prepareCardPayment(input);
    await expectLater(
      api.placeCardOrder(input, card: card, authenticate: (_) async {}),
      throwsA(isA<PaymentDeclinedException>()),
    );
    expect((await api.prepareCardPayment(input)).confirmationPending, false);
    expect(gateway.preparations, 2);
    expect(await cache.get('server_quote'), isNull);
  });
}
