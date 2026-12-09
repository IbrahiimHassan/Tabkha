import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/cart/screens/cart_screen.dart';

import '../../support/test_app.dart' as support;

Future<CartController> _pumpCart(
  WidgetTester tester, {
  bool empty = false,
  String language = 'en',
  double scale = 1,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 2, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final previewDirectory = Platform.environment['TABKHA_CART_PREVIEWS'];
  var theme = AppTheme.light(useGoogleFonts: false);
  if (previewDirectory != null) {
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
          final bytes = await File('$previewDirectory/$name').readAsBytes();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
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
    initialCart: empty ? null : demoCart,
  );
  addTearDown(cart.dispose);
  await cart.setCustomer('cust_1');
  final router = GoRouter(
    initialLocation: AppPaths.cart,
    routes: [
      GoRoute(
        path: AppPaths.cart,
        name: AppRoutes.cart,
        builder: (_, _) => const CartScreen(),
      ),
      GoRoute(
        path: AppPaths.customerHome,
        name: AppRoutes.customerHome,
        builder: (_, _) => const Scaffold(body: Text('Browse destination')),
      ),
      GoRoute(
        path: AppPaths.checkout,
        name: AppRoutes.checkout,
        builder: (_, _) => const Scaffold(body: Text('Checkout destination')),
      ),
      GoRoute(
        path: AppPaths.settings,
        name: AppRoutes.settings,
        builder: (_, _) => const Scaffold(body: Text('Settings destination')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: cart,
      child: MaterialApp.router(
        routerConfig: router,
        theme: theme,
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: RepaintBoundary(key: const Key('cart-preview'), child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (previewDirectory != null && !empty) {
    await tester.runAsync(() async {
      final context = tester.element(find.byType(CartScreen));
      await Future.wait(
        demoCart.items.map(
          (item) => precacheImage(AssetImage(item.dish.photoUrl!), context),
        ),
      );
    });
    await tester.pumpAndSettle();
  }
  return cart;
}

// Optional screenshots for checking the supplied Stitch reference at phone sizes.
Future<void> _preview(WidgetTester tester, String name) async {
  final output = Platform.environment['TABKHA_CART_PREVIEWS'];
  if (output == null) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('cart-preview')),
    );
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(output).create(recursive: true);
    await File('$output/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('customer can open the cart from Home and return', (
    tester,
  ) async {
    await support.pumpTabkha(tester);
    await support.loginAs(tester, 'sara@tabkha.test');
    await tester.tap(find.byKey(const Key('cart-button')));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-list')), findsOneWidget);
  });

  testWidgets(
    'cart updates quantities, removes dishes by swipe, and opens checkout',
    (tester) async {
      final cart = await _pumpCart(tester);
      expect(find.text('Your Cart'), findsOneWidget);
      expect(find.text('229.5 EGP'), findsOneWidget);
      await _preview(tester, 'cart');
      await tester.tap(
        find.byKey(const ValueKey('cart-increase-stitch_zucchini')),
      );
      await tester.pumpAndSettle();
      expect(find.text('315 EGP'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('dismiss-stitch_rice_pudding')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(cart.state.items.length, 1);
      expect(find.text('Rice pudding'), findsNothing);
      await tester.tap(find.byKey(const Key('cart-checkout')));
      await tester.pumpAndSettle();
      expect(find.text('Checkout destination'), findsOneWidget);
    },
  );

  testWidgets('promo entry displays invalid codes and applies a valid code', (
    tester,
  ) async {
    final cart = await _pumpCart(tester);
    await tester.tap(find.byTooltip('Remove promo code'));
    await tester.pumpAndSettle();
    expect(cart.state.promoCode, isNull);
    await tester.enterText(find.byKey(const Key('cart-promo-input')), 'WRONG');
    await tester.tap(find.byKey(const Key('cart-promo-action')));
    await tester.pumpAndSettle();
    expect(
      find.text('This code is invalid or no longer available.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const Key('cart-promo-input')),
      'WELCOME10',
    );
    await tester.tap(find.byKey(const Key('cart-promo-action')));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME10 applied, -10%'), findsOneWidget);
    expect(find.text('229.5 EGP'), findsOneWidget);
  });

  testWidgets('empty cart leads to browsing and has no checkout action', (
    tester,
  ) async {
    await _pumpCart(tester, empty: true);
    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.byKey(const Key('cart-checkout')), findsNothing);
    await _preview(tester, 'cart-empty');
    await tester.tap(find.text('Browse cooks'));
    await tester.pumpAndSettle();
    expect(find.text('Browse destination'), findsOneWidget);
  });

  testWidgets('Arabic cart fits a narrow phone with large text', (
    tester,
  ) async {
    await _pumpCart(tester, language: 'ar', scale: 1.3, width: 320);
    expect(find.text('سلة مشترياتك'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('سلة مشترياتك'))),
      TextDirection.rtl,
    );
    await _preview(tester, 'cart-arabic-large');
    await tester.scrollUntilVisible(find.byKey(const Key('cart-total')), 180);
    await tester.pumpAndSettle();
    await _preview(tester, 'cart-arabic-summary');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'switch-cook dialog preserves the cart until replacement is confirmed',
    (tester) async {
      final cart = await _pumpCart(tester);
      final context = tester.element(find.byType(CartScreen));
      final other = Vendor(
        uid: 'other',
        kitchenName: 'Other kitchen',
        bio: '',
        address: '',
        geo: demoCart.vendor!.geo,
        isVerified: true,
        verificationStatus: VerificationStatus.verified,
      );
      const dish = Dish(
        id: 'other_dish',
        vendorId: 'other',
        vendorVerified: true,
        titleAr: 'طبق',
        titleEn: 'Other dish',
        price: 10,
      );
      final cancelled = addDishToCart(context, dish, other);
      await tester.pumpAndSettle();
      expect(find.text('Start a new cart?'), findsOneWidget);
      await _preview(tester, 'cart-switch-cook');
      await tester.tap(find.text('Keep current'));
      await tester.pumpAndSettle();
      expect(await cancelled, AddToCartResult.differentCook);
      expect(cart.state.items.length, 2);
      final accepted = addDishToCart(context, dish, other);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start new'));
      await tester.pumpAndSettle();
      expect(await accepted, AddToCartResult.added);
      expect(find.text('Other kitchen'), findsOneWidget);
      expect(cart.state.items.single.dish.id, 'other_dish');
    },
  );
}
