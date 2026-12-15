import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/checkout/screens/order_placed_screen.dart';
import 'package:tabkha/features/discovery/screens/customer_home_screen.dart';
import 'package:tabkha/features/orders/order_contact.dart';
import 'package:tabkha/features/orders/screens/cook_dashboard_screen.dart';
import 'package:tabkha/features/orders/screens/order_tracking_screen.dart';
import 'package:tabkha/main.dart';

import '../../support/test_app.dart' as support;
import '../../support/tracking_test_orders.dart';

class _Harness {
  _Harness(this.orders, this.accounts, this.router, this.preview);
  final TrackingTestOrders orders;
  final MockAuthRepository accounts;
  final GoRouter router;
  final GlobalKey preview;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  List<Order>? seed,
  TrackingTestOrders? repository,
  String? email = 'sara@tabkha.test',
  String language = 'en',
  bool large = false,
  double width = 430,
  bool kitchenPhoto = false,
  OrderContactSource? contact,
}) async {
  tester.view.physicalSize = Size(width, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    SettingsController.languageKey: language,
    SettingsController.largeTextKey: large,
  });
  final settings = SettingsController(await SharedPreferences.getInstance());
  final accounts = MockAuthRepository(seeded: true);
  if (email != null) await accounts.signIn(email, 'password123');
  final vendors = MockVendorRepository();
  if (kitchenPhoto) {
    final vendor = (await vendors.get(SeedData.verifiedCookId))!;
    await vendors.update(
      vendor.copyWith(kitchenPhotoUrls: ['assets/cart/stuffed_zucchini.jpg']),
    );
  }
  final auth = AuthController(accounts, MockUserRepository(), vendors);
  final orders = repository ?? TrackingTestOrders();
  for (final order in seed ?? [trackingOrder()]) {
    await orders.create(order);
  }
  final preview = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: preview,
      child: TabkhaApp(
        auth: auth,
        vendors: vendors,
        settings: settings,
        orders: orders,
        orderContact: contact ?? MockOrderContactSource(),
        useGoogleFonts: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
  final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    settings.dispose();
    orders.dispose();
    await orders.documentEvents?.close();
  });
  return _Harness(orders, accounts, router, preview);
}

Future<void> _open(
  WidgetTester tester,
  _Harness h, {
  String id = 'track-order',
}) async {
  h.router.goNamed(AppRoutes.orderTracking, pathParameters: {'orderId': id});
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('tracking-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, _Harness h, String name) async {
  final directory = Platform.environment['TABKHA_TRACKING_PREVIEWS'];
  if (directory == null) return;
  await tester.pump();
  final boundary =
      h.preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File('$directory/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    final fontPath = Platform.environment['TABKHA_PREVIEW_FONT'];
    if (fontPath == null) return;
    await (FontLoader('Roboto')..addFont(
          Future.value(
            ByteData.sublistView(await File(fontPath).readAsBytes()),
          ),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('tracking shows the current kitchen photo and verified badge', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      kitchenPhoto: true,
      seed: [trackingOrder(status: OrderStatus.preparing)],
    );
    await _open(tester, h);
    expect(find.byKey(const Key('tracking-verified')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('tracking-kitchen-photo')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tracking-view-kitchen')), findsOneWidget);
    expect(find.text('The kitchen is preparing your meal.'), findsOneWidget);
    expect(find.textContaining('Est.'), findsNothing);
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/cart/stuffed_zucchini.jpg'),
        tester.element(find.byKey(const Key('tracking-kitchen-photo'))),
      ),
    );
    await tester.pump();
    await _capture(tester, h, 'tracking-stitch-photo');
  });

  testWidgets(
    'customer opens active tracking from Home and sees cook status updates live',
    (tester) async {
      final h = await _pump(tester);
      await _tap(tester, 'track-active-track-order');
      expect(find.byType(OrderTrackingScreen), findsOneWidget);
      expect(h.orders.watchedIds, ['track-order']);
      expect(find.byKey(const Key('tracking-cancel')), findsOneWidget);
      await h.orders.create(trackingOrder(status: OrderStatus.preparing));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('tracking-status-preparing')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tracking-cancel')), findsNothing);
      expect(find.text('The kitchen is preparing your meal.'), findsOneWidget);
      await _capture(tester, h, 'tracking-preparing');
    },
  );

  testWidgets(
    'confirmation can keep or cancel an order through the shared repository',
    (tester) async {
      final h = await _pump(tester);
      await _open(tester, h);
      await _capture(tester, h, 'tracking-placed');
      await _tap(tester, 'tracking-cancel');
      await _tap(tester, 'tracking-keep-order');
      expect(h.orders.calls, isEmpty);
      await _tap(tester, 'tracking-cancel');
      await _capture(tester, h, 'tracking-confirm-cancel');
      await _tap(tester, 'tracking-confirm-cancel');
      expect(h.orders.calls.single.status, OrderStatus.cancelled);
      expect(h.orders.calls.single.expected, OrderStatus.placed);
      expect(h.orders.calls.single.by, SeedData.customer1Id);
      expect(
        find.byKey(const ValueKey('tracking-status-cancelled')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tracking-cancel')), findsNothing);
      expect(
        find.byKey(const ValueKey('tracking-stage-out_for_delivery')),
        findsNothing,
      );
      await _capture(tester, h, 'tracking-cancelled');
    },
  );

  testWidgets('acceptance while confirmation is open cannot be overwritten', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _open(tester, h);
    await _tap(tester, 'tracking-cancel');
    await h.orders.create(trackingOrder(status: OrderStatus.accepted));
    await tester.pumpAndSettle();
    await _tap(tester, 'tracking-confirm-cancel');
    expect(h.orders.calls, isEmpty);
    expect(
      find.byKey(const ValueKey('tracking-status-accepted')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tracking-cancel-error')), findsOneWidget);
    expect(find.byKey(const Key('tracking-cancel')), findsNothing);
  });

  testWidgets(
    'network failure leaves status unchanged and allows cancellation retry',
    (tester) async {
      final h = await _pump(tester);
      await _open(tester, h);
      h.orders.failure = FirebaseFunctionsException(
        code: 'unavailable',
        message: 'offline',
      );
      await _tap(tester, 'tracking-cancel');
      await _tap(tester, 'tracking-confirm-cancel');
      expect(find.byKey(const Key('tracking-cancel-error')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('tracking-status-placed')),
        findsOneWidget,
      );
      await _capture(tester, h, 'tracking-network-error');
      h.orders.failure = null;
      await _tap(tester, 'tracking-cancel');
      await _tap(tester, 'tracking-confirm-cancel');
      expect(
        find.byKey(const ValueKey('tracking-status-cancelled')),
        findsOneWidget,
      );
    },
  );

  testWidgets('an in-flight cancellation disables duplicate taps', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _open(tester, h);
    h.orders.gate = Completer<void>();
    await _tap(tester, 'tracking-cancel');
    await tester.tap(find.byKey(const Key('tracking-confirm-cancel')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('tracking-cancel')))
          .onPressed,
      isNull,
    );
    expect(find.text('Cancelling…'), findsOneWidget);
    expect(h.orders.calls, hasLength(1));
    expect((await h.orders.get('track-order'))!.status, OrderStatus.placed);
    h.orders.gate!.complete();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('tracking-status-cancelled')),
      findsOneWidget,
    );
  });

  for (final delivery in ['pickup', 'delivery']) {
    testWidgets('$delivery uses the correct handoff stage', (tester) async {
      final h = await _pump(
        tester,
        seed: [
          trackingOrder(deliveryType: delivery, status: OrderStatus.ready),
        ],
      );
      await _open(tester, h);
      final stage = delivery == 'pickup' ? 'picked_up' : 'out_for_delivery';
      final other = delivery == 'pickup' ? 'out_for_delivery' : 'picked_up';
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('tracking-stage-$stage')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(ValueKey('tracking-stage-$stage')), findsOneWidget);
      expect(find.byKey(ValueKey('tracking-stage-$other')), findsNothing);
      expect(find.byKey(const Key('tracking-cancel')), findsNothing);
    });
  }

  for (final status in [
    OrderStatus.rejected,
    OrderStatus.delivered,
    OrderStatus.rated,
  ]) {
    testWidgets('${status.value} has a terminal state and no cancellation', (
      tester,
    ) async {
      final h = await _pump(tester, seed: [trackingOrder(status: status)]);
      await _open(tester, h);
      expect(
        find.byKey(ValueKey('tracking-status-${status.value}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tracking-cancel')), findsNothing);
      if (status != OrderStatus.rejected) {
        expect(find.text('Enjoy your meal!'), findsOneWidget);
      }
      await _capture(tester, h, 'tracking-${status.value}');
    });
  }

  testWidgets(
    'missing and another customer’s orders share the unavailable state',
    (tester) async {
      final h = await _pump(
        tester,
        seed: [trackingOrder(customerId: SeedData.customer2Id)],
      );
      await _open(tester, h);
      expect(find.byKey(const Key('tracking-unavailable')), findsOneWidget);
      expect(find.text('Stuffed cabbage'), findsNothing);
      await _open(tester, h, id: 'does-not-exist');
      expect(find.byKey(const Key('tracking-unavailable')), findsOneWidget);
      expect(h.orders.calls, isEmpty);
    },
  );

  testWidgets('switching customers removes the previous order immediately', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _open(tester, h);
    await h.accounts.signIn('omar@tabkha.test', 'password123');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tracking-unavailable')), findsOneWidget);
    expect(find.text('Stuffed cabbage'), findsNothing);
    expect(find.byKey(const Key('tracking-cancel')), findsNothing);
    expect(h.orders.activeWatches, 1);
  });

  testWidgets(
    'listener failure can retry, and leaving tracking detaches the listener',
    (tester) async {
      final repository = TrackingTestOrders()..failWatch = true;
      final h = await _pump(tester, repository: repository);
      await _open(tester, h);
      expect(
        find.text(
          'Could not load your order. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      repository.failWatch = false;
      await _tap(tester, 'tracking-retry');
      expect(
        find.byKey(const ValueKey('tracking-status-placed')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
      expect(h.orders.activeWatches, 0);
      expect(
        find.byKey(const ValueKey('track-active-track-order')),
        findsOneWidget,
      );
    },
  );

  testWidgets('a cook cannot enter the customer tracking route', (
    tester,
  ) async {
    final h = await _pump(tester, email: 'cook@tabkha.test');
    await _open(tester, h);
    expect(find.byType(CookDashboardScreen), findsOneWidget);
    expect(h.orders.watchedIds, isEmpty);
  });

  testWidgets(
    'checkout confirmation opens tracking through the application router',
    (tester) async {
      await support.pumpTabkha(tester, seedCart: true);
      await support.loginAs(tester, 'sara@tabkha.test');
      await support.openDemoCart(tester);
      await tester.tap(find.byKey(const Key('cart-checkout')));
      await tester.pumpAndSettle();
      await _tap(tester, 'checkout-delivery-pickup');
      await _tap(tester, 'checkout-submit');
      expect(find.byType(OrderPlacedScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('checkout-track-order')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, 'checkout-track-order');
      expect(find.byType(OrderTrackingScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('tracking-status-placed')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in ['en', 'ar']) {
    testWidgets('$language tracking and confirmation fit large text at 320px', (
      tester,
    ) async {
      final h = await _pump(
        tester,
        language: language,
        large: true,
        width: 320,
      );
      await _open(tester, h);
      expect(tester.takeException(), isNull);
      if (language == 'ar') {
        expect(
          Directionality.of(tester.element(find.byType(OrderTrackingScreen))),
          TextDirection.rtl,
        );
      }
      await _capture(tester, h, 'tracking-$language-large');
      await _tap(tester, 'tracking-cancel');
      expect(tester.takeException(), isNull);
      await _capture(tester, h, 'tracking-confirm-$language-large');
      await _tap(tester, 'tracking-keep-order');
      await h.orders.create(trackingOrder(status: OrderStatus.delivered));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  group('contact the cook', () {
    testWidgets('appears once the cook accepts, with the phone number', (tester) async {
      final h = await _pump(tester, seed: [trackingOrder(status: OrderStatus.accepted)]);
      await _open(tester, h);
      expect(find.byKey(const Key('cook-contact-card')), findsOneWidget);
      expect(find.byKey(const Key('cook-contact-phone')), findsOneWidget);
    });

    testWidgets('is hidden while the order is still waiting for the cook', (tester) async {
      final h = await _pump(tester);
      await _open(tester, h);
      expect(find.byKey(const Key('cook-contact-card')), findsNothing);
    });

    testWidgets('is hidden for a rejected order', (tester) async {
      final h = await _pump(tester, seed: [trackingOrder(status: OrderStatus.rejected)]);
      await _open(tester, h);
      expect(find.byKey(const Key('cook-contact-card')), findsNothing);
    });
  });
}
