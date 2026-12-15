import '../../support/fake_checkout_repository.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/checkout.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/cart/screens/cart_screen.dart';
import 'package:tabkha/features/checkout/checkout_controller.dart';
import 'package:tabkha/features/checkout/checkout_repository.dart';
import 'package:tabkha/features/checkout/screens/card_payment_screen.dart';
import 'package:tabkha/features/checkout/screens/checkout_screen.dart';
import 'package:tabkha/features/checkout/screens/order_placed_screen.dart';
import 'package:tabkha/features/checkout/widgets/payment_card_preview.dart';

import '../../support/test_app.dart' as support;
import '../../support/stitch_preview.dart';

Future<(CartController, CheckoutController, LocalOrderRepository)> pumpCheckout(
  WidgetTester tester, {
  String language = 'en',
  double scale = 1,
  double width = 390,
  bool live = false,
  bool fromCart = false,
  bool withAddress = true,
}) async {
  tester.view.physicalSize = Size(width * 2, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  var theme = AppTheme.light(useGoogleFonts: false);
  final previews = Platform.environment['TABKHA_CHECKOUT_PREVIEWS'];
  if (previews != null) {
    await tester.runAsync(() async {
      for (final entry in {
        'Poppins': [
          'Poppins-Regular.ttf',
          'Poppins-SemiBold.ttf',
          'Poppins-Bold.ttf',
        ],
        'Cairo': ['Cairo.ttf'],
        'MaterialIcons': ['MaterialIcons.otf'],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final name in entry.value) {
          loader.addFont(
            Future.value(
              ByteData.sublistView(await File('$previews/$name').readAsBytes()),
            ),
          );
        }
        await loader.load();
      }
    });
    theme = theme.copyWith(
      textTheme: theme.textTheme.apply(
        fontFamily: 'Poppins',
        fontFamilyFallback: const ['Cairo'],
      ),
    );
  }
  final cart = CartController(
    storage: MemoryCartStorage(),
    promos: MockPromoCodeRepository(),
    initialCart: demoCart,
  );
  await cart.setCustomer('cust_1');
  final orders = LocalOrderRepository();
  final checkout = CheckoutController(
    cart: cart,
    repository: live
        ? const UnavailableCheckoutRepository()
        : FakeCheckoutRepository(orders),
  );
  if (withAddress) {
    checkout.update(
      address: const CheckoutAddress(
        street: 'Nasr City, Street 9, Building 12',
        details: 'Floor 3, Apt 6 · Ring bell',
      ),
    );
  }
  addTearDown(checkout.dispose);
  addTearDown(cart.dispose);
  addTearDown(orders.dispose);
  final router = GoRouter(
    initialLocation: fromCart ? AppPaths.cart : AppPaths.checkout,
    routes: [
      GoRoute(
        path: AppPaths.cart,
        name: AppRoutes.cart,
        builder: (_, _) => const CartScreen(),
      ),
      GoRoute(
        path: AppPaths.checkout,
        name: AppRoutes.checkout,
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: AppPaths.cardPayment,
        name: AppRoutes.cardPayment,
        builder: (_, _) => const CardPaymentScreen(),
      ),
      GoRoute(
        path: AppPaths.orderPlaced,
        name: AppRoutes.orderPlaced,
        builder: (_, state) =>
            OrderPlacedScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: AppPaths.customerHome,
        name: AppRoutes.customerHome,
        builder: (_, _) => const Scaffold(body: Text('Home destination')),
      ),
      GoRoute(
        path: AppPaths.settings,
        name: AppRoutes.settings,
        builder: (_, _) => const Scaffold(body: Text('Settings destination')),
      ),
      GoRoute(
        path: AppPaths.profile,
        name: AppRoutes.profile,
        builder: (_, _) => const Scaffold(body: Text('Profile destination')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    StitchPreview(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: checkout),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: theme,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(
              key: const Key('checkout-preview-boundary'),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (cart, checkout, orders);
}

Future<void> preview(WidgetTester tester, String name) async {
  final directory = Platform.environment['TABKHA_CHECKOUT_PREVIEWS'];
  if (directory == null) {
    await captureStitchPreview(tester, name);
    return;
  }
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('checkout-preview-boundary')),
    );
    final picture = await boundary.toImage(pixelRatio: 2);
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    await File('$directory/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    picture.dispose();
  });
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> fillCard(WidgetTester tester) async {
  for (final entry in {
    'card-number': '5123456789012346',
    'card-holder': 'Sara Ali',
    'card-expiry': '1230',
    'card-cvv': '123',
  }.entries) {
    final field = find.byKey(Key(entry.key));
    await reveal(tester, field);
    await tester.enterText(field, entry.value);
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadStitchPreviewFonts);
  testWidgets('the add-address button is a short label that fits', (tester) async {
    for (final width in [320.0, 360.0]) {
      final (_, checkout, _) = await pumpCheckout(tester, width: width, withAddress: false);
      checkout.update(deliveryMethod: DeliveryMethod.delivery);
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('checkout-edit-address'));
      await reveal(tester, button);
      expect(find.descendant(of: button, matching: find.text('Add')), findsOneWidget);
      final hint = find.text('Add delivery address');
      expect(hint, findsOneWidget);
      // The short button label stays on one line (the old long label wrapped
      // letter by letter), and the row does not overflow.
      final label = find.descendant(of: button, matching: find.text('Add'));
      expect(tester.getSize(label).height, lessThan(30), reason: 'width $width');
      expect(tester.getSize(button).width, greaterThan(tester.getSize(label).width));
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('checkout header has no profile or settings icon', (tester) async {
    await pumpCheckout(tester);
    final context = tester.element(find.byType(CheckoutScreen));
    final l = AppLocalizations.of(context);
    expect(find.byTooltip(l.profileTooltip), findsNothing);
    expect(find.byTooltip(l.settingsTooltip), findsNothing);
    expect(find.byIcon(Icons.person_outline), findsNothing);
  });
  testWidgets(
    'app providers connect Sara login, cart, checkout and confirmation',
    (tester) async {
      await support.pumpTabkha(tester, seedCart: true);
      await support.loginAs(tester, 'sara@tabkha.test');
      await support.openDemoCart(tester);
      await tester.tap(find.byKey(const Key('cart-checkout')));
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('checkout-delivery-pickup')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkout-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(OrderPlacedScreen), findsOneWidget);
      expect(find.text('Order placed!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'cart opens checkout; delivery choices update the fee and retain an edited address',
    (tester) async {
      final (_, checkout, _) = await pumpCheckout(tester, fromCart: true);
      await tester.tap(find.byKey(const Key('cart-checkout')));
      await tester.pumpAndSettle();
      expect(find.byType(CheckoutScreen), findsOneWidget);
      expect(checkout.quote.totalCents, 24450);
      await preview(tester, 'checkout-delivery');
      await tester.tap(find.byKey(const ValueKey('checkout-delivery-pickup')));
      await tester.pumpAndSettle();
      expect(checkout.quote.totalCents, 22950);
      expect(find.byKey(const Key('checkout-address-card')), findsNothing);
      await preview(tester, 'checkout-pickup');
      await tester.tap(
        find.byKey(const ValueKey('checkout-delivery-delivery')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkout-edit-address')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('checkout-address-street')),
        '',
      );
      await tester.tap(find.byKey(const Key('checkout-save-address')));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a complete street and building address.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('checkout-address-street')),
        '10 Test Street, Maadi',
      );
      await tester.enterText(
        find.byKey(const Key('checkout-address-details')),
        'Floor 2',
      );
      await preview(tester, 'checkout-address-editor');
      await tester.tap(find.byKey(const Key('checkout-save-address')));
      await tester.pumpAndSettle();
      expect(find.text('10 Test Street, Maadi'), findsOneWidget);
      expect(checkout.draft.address!.details, 'Floor 2');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the promo is entered in the cart only; checkout just shows its discount',
    (tester) async {
      final (cart, checkout, _) = await pumpCheckout(tester);
      // Checkout never offers a promo box, with or without a code applied.
      expect(find.byKey(const Key('checkout-add-promo')), findsNothing);
      expect(find.byKey(const Key('checkout-promo-input')), findsNothing);
      expect(cart.state.promoCode, isNotNull);
      await cart.removePromo();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkout-add-promo')), findsNothing);
      // A code applied in the cart changes the total checkout shows.
      expect(await cart.applyPromo('WRONG'), ApplyPromoResult.invalid);
      expect(await cart.applyPromo(' welcome10 '), ApplyPromoResult.applied);
      await tester.pumpAndSettle();
      expect(checkout.quote.totalCents, 24450);
      await reveal(tester, find.byKey(const Key('checkout-total')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'custom card fields validate, show the CVV, and flip on CVV focus',
    (tester) async {
      final (cart, checkout, _) = await pumpCheckout(tester);
      await reveal(tester, find.byKey(const Key('checkout-payment-card')));
      await tester.tap(find.byKey(const Key('checkout-payment-card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkout-submit')));
      await tester.pumpAndSettle();
      expect(checkout.cardSession, isNotNull);
      await tester.tap(find.byKey(const Key('card-pay')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid card number.'), findsOneWidget);
      expect(cart.state.isEmpty, false);
      await fillCard(tester);
      final cvv = find.byKey(const Key('card-cvv'));
      await reveal(tester, cvv);
      await tester.tap(cvv);
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(PaymentCardPreview)).top,
        greaterThanOrEqualTo(0),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('payment-card-back')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('payment-card-cvv'))).data,
        '123',
      );
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: cvv, matching: find.byType(EditableText)),
            )
            .obscureText,
        isFalse,
      );
      await preview(tester, 'checkout-custom-card-back');
      expect(find.byKey(const Key('payment-card-front')), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('payment-card-front')), findsOneWidget);
      expect(find.text('••••  ••••  ••••  2346'), findsOneWidget);
      expect(find.text('SARA ALI'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await preview(tester, 'checkout-custom-card');
    },
  );

  testWidgets('cash order saves, clears cart and system back returns Home', (
    tester,
  ) async {
    final (cart, checkout, _) = await pumpCheckout(tester);
    await tester.tap(find.byKey(const Key('checkout-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Order placed!'), findsOneWidget);
    expect(cart.state.isEmpty, isTrue);
    expect(checkout.receipt!.order.paymentMethod, 'cash');
    expect(
      find.byKey(const Key('checkout-success-celebration')),
      findsOneWidget,
    );
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('45 to 60 min'), findsNothing);
    await preview(tester, 'checkout-order-placed');
    await reveal(tester, find.byKey(const Key('checkout-back-guidance')));
    expect(
      find.text(
        'Pressing the system back button returns to Home, not Checkout.',
      ),
      findsOneWidget,
    );
    await reveal(tester, find.byKey(const Key('checkout-view-receipt')));
    await tester.tap(find.byKey(const Key('checkout-view-receipt')));
    await tester.pumpAndSettle();
    expect(find.text('Order details'), findsOneWidget);
    expect(
      find.text('Nasr City, Street 9, Building 12\nFloor 3, Apt 6 · Ring bell'),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
  });

  testWidgets('card decline is recoverable; approval creates an order', (
    tester,
  ) async {
    final (cart, checkout, _) = await pumpCheckout(tester);
    await reveal(tester, find.byKey(const Key('checkout-payment-card')));
    await tester.tap(find.byKey(const Key('checkout-payment-card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('checkout-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(CardPaymentScreen), findsOneWidget);
    await preview(tester, 'checkout-card');
    await reveal(tester, find.byKey(const Key('card-return-checkout')));
    await tester.tap(find.byKey(const Key('card-return-checkout')));
    await tester.pumpAndSettle();
    expect(checkout.draft.paymentMethod, CheckoutPaymentMethod.card);
    expect(cart.state.isEmpty, isFalse);
    await tester.tap(find.byKey(const Key('checkout-submit')));
    await tester.pumpAndSettle();
    await fillCard(tester);
    (checkout.repository as FakeCheckoutRepository).declineNextPayment = true;
    await tester.tap(find.byKey(const Key('card-pay')));
    await tester.pump(const Duration(milliseconds: 20));
    await preview(tester, 'checkout-card-processing');
    await tester.pumpAndSettle();
    expect(find.text('Payment declined'), findsOneWidget);
    expect(cart.state.isEmpty, isFalse);
    await preview(tester, 'checkout-card-declined');
    await tester.tap(find.byKey(const Key('card-pay')));
    await tester.pumpAndSettle();
    await fillCard(tester);
    await tester.tap(find.byKey(const Key('card-pay')));
    await tester.pumpAndSettle();
    expect(find.text('Order placed!'), findsOneWidget);
    expect(checkout.receipt!.order.paymentMethod, 'card');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Arabic checkout, card, and confirmation fit a narrow phone with large text',
    (tester) async {
      await pumpCheckout(tester, language: 'ar', scale: 1.3, width: 320);
      await preview(tester, 'checkout-arabic');
      await reveal(tester, find.byKey(const Key('checkout-payment-card')));
      await tester.tap(find.byKey(const Key('checkout-payment-card')));
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const Key('checkout-total')));
      await preview(tester, 'checkout-arabic-summary');
      await tester.tap(find.byKey(const Key('checkout-submit')));
      await tester.pumpAndSettle();
      await preview(tester, 'checkout-arabic-card');
      await fillCard(tester);
      await tester.tap(find.byKey(const Key('card-pay')));
      await tester.pumpAndSettle();
      await preview(tester, 'checkout-arabic-confirmation');
      expect(find.byType(OrderPlacedScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'live checkout shows its unavailable state without allowing submission',
    (tester) async {
      await pumpCheckout(tester, live: true);
      final button = tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const Key('checkout-submit')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
      expect(
        find.textContaining('Checkout is not connected yet.'),
        findsOneWidget,
      );
    },
  );
}
