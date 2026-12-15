import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/checkout/screens/checkout_screen.dart';
import 'package:tabkha/features/checkout/screens/card_payment_screen.dart';
import 'package:tabkha/features/checkout/screens/order_placed_screen.dart';
import 'package:tabkha/features/orders/screens/cook_dashboard_screen.dart';
import 'package:tabkha/features/orders/screens/order_tracking_screen.dart';
import 'package:tabkha/main.dart';
import 'package:tabkha/services/mock/mock_commerce.dart';

import '../../support/test_app.dart' as support;

class _Harness {
  _Harness(this.accounts, this.commerce, this.auth);
  final MockAuthRepository accounts;
  final MockCommerce commerce;
  final AuthController auth;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  bool finishedSamples = false,
  String language = 'en',
  bool large = false,
}) async {
  tester.view.physicalSize = const Size(390, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    SettingsController.languageKey: language,
    SettingsController.largeTextKey: large,
  });
  final settings = SettingsController(await SharedPreferences.getInstance());
  final accounts = MockAuthRepository(seeded: true);
  await accounts.signIn('sara@tabkha.test', 'password123');
  final users = MockUserRepository();
  final vendors = MockVendorRepository();
  final dishes = MockDishRepository();
  final orders = LocalOrderRepository();
  final commerce = MockCommerce(
    orders: orders,
    vendors: vendors,
    dishes: dishes,
    promos: MockPromoCodeRepository(),
  );
  await commerce.initialize();
  if (finishedSamples) {
    for (final order in SeedData.orders) {
      await orders.create(order.copyWith(status: OrderStatus.delivered));
    }
  }
  final auth = AuthController(accounts, users, vendors);
  // Use the actual application mock bundle, not FakeCheckoutRepository.
  await tester.pumpWidget(
    TabkhaApp(
      auth: auth,
      settings: settings,
      vendors: vendors,
      dishes: dishes,
      mockCommerce: commerce,
      promoCodes: commerce.promos,
      useGoogleFonts: false,
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    settings.dispose();
    orders.dispose();
  });
  return _Harness(accounts, commerce, auth);
}

Future<void> _tap(
  WidgetTester tester,
  String key, {
  bool scroll = false,
}) async {
  final f = find.byKey(ValueKey(key));
  if (scroll) {
    await tester.scrollUntilVisible(
      f,
      220,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  expect(f.hitTestable(), findsOneWidget);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _checkout(WidgetTester tester) async {
  await support.openDemoCart(tester);
  await _tap(tester, 'cart-checkout');
  expect(find.byType(CheckoutScreen), findsOneWidget);
  final l = AppLocalizations.of(tester.element(find.byType(CheckoutScreen)));
  expect(find.text(l.mockCheckoutTitle), findsOneWidget);
  await _tap(tester, 'checkout-delivery-pickup');
}

void main() {
  testWidgets(
    'mock cash checkout reaches tracking and the same order appears under the mock cook',
    (tester) async {
      final h = await _pump(tester);
      await _checkout(tester);
      await _tap(tester, 'checkout-submit');
      expect(find.byType(OrderPlacedScreen), findsOneWidget);
      final id = tester
          .widget<OrderPlacedScreen>(find.byType(OrderPlacedScreen))
          .orderId;
      final created = (await h.commerce.orders.get(id))!;
      expect(created.vendorId, SeedData.verifiedCookId);
      await _tap(tester, 'checkout-track-order', scroll: true);
      expect(find.byType(OrderTrackingScreen), findsOneWidget);
      await h.auth.logout();
      await tester.pumpAndSettle();
      await h.auth.login('cook@tabkha.test', 'password123');
      await tester.pumpAndSettle();
      expect(
        find.byType(CookDashboardScreen),
        findsOneWidget,
        reason:
            '${h.auth.session.user?.role} / ${h.auth.session.vendor?.verificationStatus} / ${h.auth.session.vendor?.isVerified}',
      );
      await _tap(tester, 'view-cook-orders');
      await _tap(tester, 'cook-order-details-${created.id}', scroll: true);
      await _tap(tester, 'order-${created.id}-accept');
      await _tap(tester, 'order-${created.id}-prepare');
      await h.auth.logout();
      await tester.pumpAndSettle();
      await h.auth.login('sara@tabkha.test', 'password123');
      await tester.pumpAndSettle();
      await _tap(tester, 'track-active-${created.id}', scroll: true);
      expect(
        find.byKey(const ValueKey('tracking-status-preparing')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mock card checkout succeeds locally with a visible demo notice',
    (tester) async {
      final h = await _pump(tester);
      await _checkout(tester);
      await _tap(tester, 'checkout-payment-card', scroll: true);
      await _tap(tester, 'checkout-submit');
      expect(find.byType(CardPaymentScreen), findsOneWidget);
      expect(find.text('Demo checkout'), findsOneWidget);
      for (final field in {
        'card-number': '5123456789012346',
        'card-holder': 'MOCK CUSTOMER',
        'card-expiry': '1230',
        'card-cvv': '123',
      }.entries) {
        final f = find.byKey(Key(field.key));
        await tester.scrollUntilVisible(
          f,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(f, field.value);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await _tap(tester, 'card-pay');
      expect(find.byType(OrderPlacedScreen), findsOneWidget);
      final id = tester
          .widget<OrderPlacedScreen>(find.byType(OrderPlacedScreen))
          .orderId;
      final created = (await h.commerce.orders.get(id))!;
      expect(created.paymentMethod, 'card');
      expect(
        (await h.commerce.orders.getReceipt(created.id))!.paymentReference,
        startsWith('mock-payment-'),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reload sample orders restores an empty mock queue without clearing other orders',
    (tester) async {
      final h = await _pump(tester, finishedSamples: true);
      await h.commerce.orders.create(
        Order.fromMap({
          ...SeedData.orders.first.toMap(),
          'id': 'custom-order',
          'status': 'delivered',
        }),
      );
      await _tap(tester, 'reload-mock-orders');
      expect(
        (await h.commerce.orders.get('order_1'))!.status,
        OrderStatus.placed,
      );
      expect(await h.commerce.orders.get('custom-order'), isNotNull);
      await h.auth.logout();
      await tester.pumpAndSettle();
      await h.auth.login('cook@tabkha.test', 'password123');
      await tester.pumpAndSettle();
      expect(
        find.byType(CookDashboardScreen),
        findsOneWidget,
        reason:
            '${h.auth.session.user?.role} / ${h.auth.session.vendor?.verificationStatus} / ${h.auth.session.vendor?.isVerified}',
      );
      await _tap(tester, 'view-cook-orders');
      expect(find.byKey(const Key('reload-mock-orders')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('cook-order-card-order_1')),
        findsOneWidget,
      );
    },
  );

  testWidgets('Arabic mock checkout and reset controls work with large text', (
    tester,
  ) async {
    await _pump(tester, language: 'ar', large: true);
    await _checkout(tester);
    expect(tester.takeException(), isNull);
    await _tap(tester, 'checkout-submit');
    expect(find.byType(OrderPlacedScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
