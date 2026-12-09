import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/dishes/dish_repository.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/orders/order_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/core/vendors/vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/orders/screens/order_history_screen.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_storage.dart';

import '../../support/tracking_test_orders.dart';
import '../../support/stitch_preview.dart';

class _HistoryOrders extends LocalOrderRepository {
  bool failing = false;
  bool waiting = false;
  final watchedCustomers = <String>[];

  @override
  Stream<List<Order>> watchForCustomer(String customerId) {
    watchedCustomers.add(customerId);
    if (waiting) return const Stream.empty();
    if (failing) {
      return Stream.error(
        FirebaseFunctionsException(code: 'unavailable', message: 'offline'),
      );
    }
    return super.watchForCustomer(customerId);
  }
}

Future<({GoRouter router, AuthController auth, _HistoryOrders orders})> _pump(
  WidgetTester tester, {
  List<Order> seed = const [],
  bool failing = false,
  bool waiting = false,
  String language = 'en',
  double textScale = 1,
  double width = 430,
  CartController? cart,
}) async {
  tester.view.physicalSize = Size(width, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final accounts = MockAuthRepository(seeded: true);
  final vendors = MockVendorRepository();
  final auth = AuthController(accounts, MockUserRepository(), vendors);
  await auth.login('sara@tabkha.test', 'password123');
  final orders = _HistoryOrders()
    ..failing = failing
    ..waiting = waiting;
  for (final order in seed) {
    await orders.create(order);
  }
  final router = GoRouter(
    initialLocation: '/orders',
    routes: [
      GoRoute(
        path: '/orders',
        name: AppRoutes.orderHistory,
        builder: (_, _) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: '/home',
        name: AppRoutes.customerHome,
        builder: (_, _) => const Scaffold(body: Text('Home destination')),
      ),
      GoRoute(
        path: '/cart',
        name: AppRoutes.cart,
        builder: (_, _) => const Scaffold(body: Text('Cart destination')),
      ),
      GoRoute(
        path: '/profile',
        name: AppRoutes.profile,
        builder: (_, _) => const Scaffold(body: Text('Profile destination')),
      ),
      GoRoute(
        path: '/orders/:orderId',
        name: AppRoutes.orderTracking,
        builder: (_, state) =>
            Scaffold(body: Text('Details ${state.pathParameters['orderId']}')),
      ),
      GoRoute(
        path: '/orders/:orderId/rate',
        name: AppRoutes.rateOrder,
        builder: (_, state) =>
            Scaffold(body: Text('Rate ${state.pathParameters['orderId']}')),
      ),
    ],
  );
  await tester.pumpWidget(
    StitchPreview(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          Provider<OrderRepository>.value(value: orders),
          Provider<VendorRepository>.value(value: vendors),
          Provider<DishRepository>(create: (_) => MockDishRepository()),
          if (cart != null)
            ChangeNotifierProvider<CartController>.value(value: cart),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(useGoogleFonts: false),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    ),
  );
  if (waiting) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  } else {
    await tester.pumpAndSettle();
  }
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    auth.dispose();
    orders.dispose();
  });
  return (router: router, auth: auth, orders: orders);
}

void main() {
  setUpAll(loadStitchPreviewFonts);
  testWidgets('reorder confirms before replacing an existing cart', (
    tester,
  ) async {
    final cart = CartController(storage: MemoryCartStorage());
    addTearDown(cart.dispose);
    await cart.setCustomer(SeedData.customer1Id);
    await cart.addDish(SeedData.dishes[2], SeedData.vendors.first);
    await _pump(
      tester,
      seed: [trackingOrder(status: OrderStatus.delivered)],
      cart: cart,
    );
    await tester.tap(find.byKey(const Key('history-reorder-track-order')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Replace your cart?'), findsOneWidget);
    await tester.tap(find.text('Keep cart'));
    await tester.pumpAndSettle();
    expect(cart.state.items.single.dish.id, 'dish_3');
    await tester.tap(find.byKey(const Key('history-reorder-track-order')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Replace and reorder'));
    await tester.pumpAndSettle();
    expect(find.text('Cart destination'), findsOneWidget);
    expect(cart.state.items.single.dish.id, 'dish_1');
    expect(cart.state.items.single.quantity, 2);
  });
  testWidgets(
    'past purchase snapshots include final status, total and rating action',
    (tester) async {
      final cart = CartController(storage: MemoryCartStorage());
      addTearDown(cart.dispose);
      await cart.setCustomer(SeedData.customer1Id);
      await _pump(
        tester,
        cart: cart,
        seed: [
          trackingOrder(status: OrderStatus.delivered),
          trackingOrder(
            id: 'foreign',
            customerId: SeedData.customer2Id,
            status: OrderStatus.delivered,
          ),
          trackingOrder(id: 'active'),
        ],
      );
      expect(find.text('Order history'), findsOneWidget);
      expect(find.text('2 × Stuffed cabbage'), findsOneWidget);
      expect(find.text('Delivered'), findsOneWidget);
      expect(find.text('195 EGP'), findsOneWidget);
      expect(find.byKey(const Key('rate-order-entry')), findsOneWidget);
      expect(find.byKey(const Key('history-order-foreign')), findsNothing);
      expect(find.byKey(const Key('history-order-active')), findsNothing);
      await captureStitchPreview(tester, '20-order-history');
      await tester.tap(find.byKey(const Key('history-details-track-order')));
      await tester.pumpAndSettle();
      expect(find.text('Details track-order'), findsOneWidget);
    },
  );

  testWidgets(
    'active tab follows live updates and past rated orders stay rated',
    (tester) async {
      final h = await _pump(
        tester,
        seed: [
          trackingOrder(),
          trackingOrder(id: 'rated', status: OrderStatus.rated),
        ],
      );
      expect(find.byKey(const Key('rate-order-done')), findsOneWidget);
      expect(find.byKey(const Key('rate-order-entry')), findsNothing);
      await tester.tap(find.byKey(const Key('history-tab-active')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('history-order-track-order')),
        findsOneWidget,
      );
      await h.orders.create(trackingOrder(status: OrderStatus.cancelled));
      await tester.pumpAndSettle();
      expect(find.text('No active orders.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('history-tab-past')));
      await tester.pumpAndSettle();
      expect(find.text('Cancelled'), findsOneWidget);
    },
  );

  testWidgets('empty and failed history have useful navigation and retry', (
    tester,
  ) async {
    final h = await _pump(tester, failing: true);
    expect(find.byKey(const Key('history-error')), findsOneWidget);
    h.orders.failing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No past orders yet.'), findsOneWidget);
    await tester.tap(find.text('Browse kitchens'));
    await tester.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
  });

  testWidgets('loading has a progress indicator', (tester) async {
    await _pump(tester, waiting: true);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('account replacement discards the previous customer history', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      seed: [
        trackingOrder(status: OrderStatus.delivered),
        trackingOrder(
          id: 'omar',
          customerId: SeedData.customer2Id,
          status: OrderStatus.rejected,
        ),
      ],
    );
    expect(find.byKey(const Key('history-order-track-order')), findsOneWidget);
    await h.auth.login('omar@tabkha.test', 'password123');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history-order-track-order')), findsNothing);
    expect(find.byKey(const Key('history-order-omar')), findsOneWidget);
    expect(h.orders.watchedCustomers, [
      SeedData.customer1Id,
      SeedData.customer2Id,
    ]);
  });

  testWidgets('Arabic RTL remains usable at large text on a narrow screen', (
    tester,
  ) async {
    await _pump(
      tester,
      seed: [trackingOrder(status: OrderStatus.delivered)],
      language: 'ar',
      textScale: 1.6,
      width: 320,
    );
    expect(find.text('سجل الطلبات'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(OrderHistoryScreen))),
      TextDirection.rtl,
    );
    final button = find.byKey(const Key('history-details-track-order'));
    await captureStitchPreview(tester, '20-order-history-ar-large');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Details track-order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
