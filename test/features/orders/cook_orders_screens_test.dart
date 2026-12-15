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
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/orders/screens/cook_dashboard_screen.dart';
import 'package:tabkha/features/orders/screens/cook_order_details_screen.dart';
import 'package:tabkha/features/orders/screens/incoming_orders_screen.dart';
import 'package:tabkha/features/earnings/screens/earnings_screen.dart';
import 'package:tabkha/main.dart';

Order _order(
  String id, {
  String delivery = 'pickup',
  OrderStatus status = OrderStatus.placed,
  String vendor = SeedData.verifiedCookId,
}) => Order.fromMap({
  ...SeedData.orders.first.toMap(),
  'id': id,
  'vendorId': vendor,
  'deliveryType': delivery,
  'status': status.value,
  'statusHistory': [
    StatusEntry(
      status: status,
      at: DateTime(2026, 12, 6, 12),
      by: 'customer',
    ).toMap(),
  ],
});

class _Orders extends LocalOrderRepository {
  Completer<void>? gate;
  Object? failure;
  bool failWatch = false;
  int calls = 0;

  @override
  Stream<List<Order>> watchForVendor(String vendorId) => failWatch
      ? Stream.error(
          FirebaseFunctionsException(code: 'unavailable', message: 'offline'),
        )
      : super.watchForVendor(vendorId);

  @override
  Future<void> updateStatus(
    String orderId,
    OrderStatus status, {
    required OrderStatus expectedStatus,
    String? by,
  }) async {
    calls++;
    await gate?.future;
    if (failure != null) throw failure!;
    await super.updateStatus(
      orderId,
      status,
      expectedStatus: expectedStatus,
      by: by,
    );
  }
}

class _Harness {
  _Harness(this.orders, this.auth, this.vendors, this.preview);
  final _Orders orders;
  final AuthController auth;
  final MockVendorRepository vendors;
  final GlobalKey preview;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  List<Order>? seed,
  String email = 'cook@tabkha.test',
  String language = 'en',
  bool large = false,
  bool failWatch = false,
  double width = 430,
  MockDishRepository? dishes,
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
  await accounts.signIn(email, 'password123');
  final vendors = MockVendorRepository();
  final auth = AuthController(accounts, MockUserRepository(), vendors);
  final orders = _Orders()..failWatch = failWatch;
  for (final order
      in seed ??
          [
            _order('pickup'),
            _order(
              'delivery',
              delivery: 'delivery',
              status: OrderStatus.preparing,
            ),
            _order('finished', status: OrderStatus.delivered),
            _order('foreign', vendor: 'other'),
          ]) {
    await orders.create(order);
  }
  final preview = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: preview,
      child: TabkhaApp(
        auth: auth,
        vendors: vendors,
        dishes: dishes,
        settings: settings,
        orders: orders,
        useGoogleFonts: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    settings.dispose();
    orders.dispose();
  });
  return _Harness(orders, auth, vendors, preview);
}

Future<void> _queue(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('view-cook-orders')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// Optional captures exercise the same UI assertions and keep previews outside Git.
Future<void> _capture(WidgetTester tester, _Harness h, String name) async {
  final directory = Platform.environment['TABKHA_PREVIEW_DIR'];
  if (directory == null) return;
  await tester.pump();
  final boundary =
      h.preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File('$directory/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('cook navigation opens earnings from dashboard and order queue', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('stitch-nav-incomingOrders')));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingOrdersScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('stitch-nav-earnings')));
    await tester.pumpAndSettle();
    expect(find.byType(EarningsScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('stitch-nav-incomingOrders')));
    await tester.pumpAndSettle();
    expect(find.byType(IncomingOrdersScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('stitch-nav-earnings')));
    await tester.pumpAndSettle();
    expect(find.byType(EarningsScreen), findsOneWidget);
  });
  testWidgets(
    'order details show current dish image and snapshot net earnings without payout claims',
    (tester) async {
      final dishes = MockDishRepository();
      final dish = (await dishes.get('dish_1'))!;
      await dishes.update(
        dish.copyWith(photoUrl: 'assets/cart/stuffed_zucchini.jpg', price: 999),
      );
      final h = await _pump(tester, dishes: dishes);
      await _queue(tester);
      await _tap(tester, 'cook-order-details-pickup');
      expect(
        find.byKey(const ValueKey('cook-dish-image-dish_1')),
        findsOneWidget,
      );
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/cart/stuffed_zucchini.jpg'),
          tester.element(find.byType(CookOrderDetailsScreen)),
        ),
      );
      await tester.pump();
      expect(find.text('999 EGP'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('cook-order-net')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('cook-order-net'))).data,
        '162 EGP',
      );
      expect(find.text('Net on completion'), findsOneWidget);
      expect(find.textContaining('Credited to Wallet'), findsNothing);
      await _capture(tester, h, 'order-earnings');
    },
  );
  testWidgets(
    'rejected order has zero earnings instead of a promised net payout',
    (tester) async {
      await _pump(
        tester,
        seed: [_order('cancelled', status: OrderStatus.cancelled)],
      );
      await _queue(tester);
      await _tap(tester, 'cook-orders-tab-done');
      await _tap(tester, 'cook-order-details-cancelled');
      await tester.scrollUntilVisible(
        find.byKey(const Key('cook-order-net')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('cook-order-net'))).data,
        '0 EGP',
      );
      expect(find.text('No earnings'), findsOneWidget);
    },
  );
  setUpAll(() async {
    final fontPath = Platform.environment['TABKHA_PREVIEW_FONT'];
    if (fontPath == null) return;
    final data = await File(fontPath).readAsBytes();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(data)))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets(
    'dashboard opens Stitch order queue; new arrivals and tab counts update live',
    (tester) async {
      final h = await _pump(tester);
      expect(find.byType(CookDashboardScreen), findsOneWidget);
      expect(find.text('1 new order waiting'), findsOneWidget);
      await _queue(tester);
      expect(find.byType(IncomingOrdersScreen), findsOneWidget);
      expect(find.text('New (1)'), findsOneWidget);
      expect(find.text('Active (1)'), findsOneWidget);
      expect(find.text('Done (1)'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('cook-order-card-foreign')),
        findsNothing,
      );
      await _capture(tester, h, 'incoming-orders');
      await h.orders.create(_order('arrived'));
      await tester.pumpAndSettle();
      expect(find.text('New (2)'), findsOneWidget);
      await _tap(tester, 'cook-orders-tab-active');
      expect(
        find.byKey(const ValueKey('cook-order-card-delivery')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'pickup details progress to delivery with no dispatch or later rejection button',
    (tester) async {
      final h = await _pump(tester);
      await _queue(tester);
      await _tap(tester, 'cook-order-details-pickup');
      expect(find.byType(CookOrderDetailsScreen), findsOneWidget);
      await _capture(tester, h, 'order-details');
      for (final action in [
        'accept',
        'prepare',
        'ready',
        'pickUp', // the last tap: picked up, then completed by itself
      ]) {
        if (action != 'accept') {
          expect(
            find.byKey(const ValueKey('order-pickup-reject')),
            findsNothing,
          );
        }
        expect(
          find.byKey(const ValueKey('order-pickup-dispatch')),
          findsNothing,
        );
        await _tap(tester, 'order-pickup-$action');
      }
      expect((await h.orders.get('pickup'))!.status, OrderStatus.delivered);
      await tester.scrollUntilVisible(
        find.text('This order is finished. No further actions are available.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('This order is finished. No further actions are available.'),
        findsOneWidget,
      );
      expect(find.byType(FilledButton), findsNothing);
    },
  );

  testWidgets('new order: Reject and Accept sit side by side with short labels', (tester) async {
    await _pump(tester);
    await _queue(tester);
    final accept = find.byKey(const ValueKey('order-pickup-accept'));
    final reject = find.byKey(const ValueKey('order-pickup-reject'));
    await tester.ensureVisible(accept);
    await tester.pumpAndSettle();
    expect(find.descendant(of: accept, matching: find.text('Accept')), findsOneWidget);
    expect(find.descendant(of: reject, matching: find.text('Reject')), findsOneWidget);
    expect(find.text('Accept order'), findsNothing);
    expect(find.text('Reject order'), findsNothing);
    // Same row, equal size.
    expect(tester.getCenter(accept).dy, tester.getCenter(reject).dy);
    expect(tester.getSize(accept).width, tester.getSize(reject).width);
    expect(tester.getCenter(accept).dx, isNot(tester.getCenter(reject).dx));
  });

  testWidgets('tapping Accept shows a spinner on the button until the server answers', (tester) async {
    final h = await _pump(tester);
    await _queue(tester);
    h.orders.gate = Completer<void>();
    final accept = find.byKey(const ValueKey('order-pickup-accept'));
    await tester.ensureVisible(accept);
    await tester.pumpAndSettle();
    await tester.tap(accept);
    await tester.pump();
    expect(find.byKey(const ValueKey('order-pickup-accept-spinner')), findsOneWidget);
    expect(find.descendant(of: accept, matching: find.text('Accept')), findsNothing);
    // Both buttons are locked while it works.
    expect(tester.widget<FilledButton>(accept).onPressed, isNull);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('order-pickup-reject'))).onPressed, isNull);
    h.orders.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('order-pickup-accept-spinner')), findsNothing);
    expect((await h.orders.get('pickup'))!.status, OrderStatus.accepted);
  });

  testWidgets('a cash delivery order is dispatched, then delivered; a pickup order ends at Picked up', (tester) async {
    final h = await _pump(
      tester,
      seed: [
        _order('cash', delivery: 'delivery', status: OrderStatus.ready),
        _order('card', status: OrderStatus.ready),
      ],
    );
    await _queue(tester);
    await tester.tap(find.byKey(const ValueKey('cook-orders-tab-active')));
    await tester.pumpAndSettle();
    final out = find.byKey(const ValueKey('order-cash-dispatch'));
    await tester.ensureVisible(out);
    await tester.pumpAndSettle();
    expect(find.descendant(of: out, matching: find.text('Out for delivery')), findsOneWidget);
    expect(find.byKey(const ValueKey('order-cash-pickUp')), findsNothing);
    final picked = find.byKey(const ValueKey('order-card-pickUp'));
    await tester.ensureVisible(picked);
    await tester.pumpAndSettle();
    expect(find.descendant(of: picked, matching: find.text('Picked up')), findsOneWidget);
    expect(find.byKey(const ValueKey('order-card-dispatch')), findsNothing);
    expect(find.text('Mark delivered'), findsNothing);
    await tester.tap(picked);
    await tester.pumpAndSettle();
    expect((await h.orders.get('card'))!.status, OrderStatus.delivered);
  });

  testWidgets('the Orders tab shows a red count of new orders, and there is no bell', (tester) async {
    await _pump(
      tester,
      seed: [_order('a'), _order('b'), _order('c', status: OrderStatus.accepted)],
    );
    final tab = find.byKey(const ValueKey('stitch-nav-incomingOrders'));
    // Two orders wait for an answer.
    expect(find.descendant(of: tab, matching: find.text('2')), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_outlined), findsNothing);
    final badge = tester.widget<Badge>(find.descendant(of: tab, matching: find.byType(Badge)));
    expect(badge.backgroundColor, const Color(0xFFD32F2F));
    expect(badge.textColor, Colors.white);
    expect(badge.isLabelVisible, isTrue);
  });

  testWidgets('no badge when there are no new orders', (tester) async {
    await _pump(tester, seed: [_order('a', status: OrderStatus.accepted)]);
    final badge = tester.widget<Badge>(find.descendant(
      of: find.byKey(const ValueKey('stitch-nav-incomingOrders')),
      matching: find.byType(Badge),
    ));
    expect(badge.isLabelVisible, isFalse);
  });

  testWidgets('delivery only exposes dispatch, then completion', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      seed: [
        _order('delivery', delivery: 'delivery', status: OrderStatus.ready),
      ],
    );
    await _queue(tester);
    await _tap(tester, 'cook-orders-tab-active');
    await _tap(tester, 'cook-order-details-delivery');
    expect(find.byKey(const ValueKey('order-delivery-pickUp')), findsNothing);
    await _tap(tester, 'order-delivery-dispatch');
    await _tap(tester, 'order-delivery-deliver');
    expect((await h.orders.get('delivery'))!.status, OrderStatus.delivered);
  });

  testWidgets('rejection sheet can be cancelled or confirmed', (tester) async {
    final h = await _pump(tester);
    await _queue(tester);
    await _tap(tester, 'order-pickup-reject');
    expect(find.text('Reject order #pickup?'), findsOneWidget);
    await _capture(tester, h, 'reject-order');
    await _tap(tester, 'keep-order');
    expect(h.orders.calls, 0);
    await _tap(tester, 'order-pickup-reject');
    await _tap(tester, 'confirm-reject-order');
    expect((await h.orders.get('pickup'))!.status, OrderStatus.rejected);
    expect(find.byKey(const Key('cook-orders-empty')), findsOneWidget);
    await _tap(tester, 'cook-orders-tab-done');
    expect(
      find.byKey(const ValueKey('cook-order-card-pickup')),
      findsOneWidget,
    );
  });

  testWidgets(
    'failed action shows recovery; an in-flight action disables duplicate taps',
    (tester) async {
      final h = await _pump(tester);
      await _queue(tester);
      await _tap(tester, 'cook-order-details-pickup');
      h.orders.failure = FirebaseFunctionsException(
        code: 'unavailable',
        message: 'offline',
      );
      await _tap(tester, 'order-pickup-accept');
      expect(
        find.textContaining(
          'Could not update the order. Check your connection',
        ),
        findsOneWidget,
      );
      expect((await h.orders.get('pickup'))!.status, OrderStatus.placed);
      await _capture(tester, h, 'order-network-error');
      h.orders.failure = null;
      h.orders.gate = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('order-pickup-accept')));
      await tester.pump();
      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey('order-pickup-accept')),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Updating order…'), findsOneWidget);
      expect(h.orders.calls, 2);
      h.orders.gate!.complete();
      await tester.pumpAndSettle();
      expect((await h.orders.get('pickup'))!.status, OrderStatus.accepted);
    },
  );

  for (final failure in {
    'unauthenticated': 'The order request could not be authenticated. Sign in again and retry.',
    'permission-denied': 'This account cannot update this order. Check that you are signed in as the verified kitchen that owns it.',
  }.entries) {
    testWidgets('${failure.key} action shows the matching recovery message', (
      tester,
    ) async {
      final h = await _pump(tester);
      await _queue(tester);
      h.orders.failure = FirebaseFunctionsException(
        code: failure.key,
        message: 'refused',
      );
      await _tap(tester, 'order-pickup-accept');
      expect(find.text(failure.value), findsOneWidget);
      expect(
        find.text(
          'A verified kitchen account is required to manage these orders.',
        ),
        findsNothing,
      );
      expect((await h.orders.get('pickup'))!.status, OrderStatus.placed);

      h.orders.failure = null;
      await _tap(tester, 'order-pickup-accept');
      expect((await h.orders.get('pickup'))!.status, OrderStatus.accepted);
      expect(find.text(failure.value), findsNothing);
    });
  }

  testWidgets(
    'cancellation during rejection confirmation cannot overwrite the customer action',
    (tester) async {
      final h = await _pump(tester);
      await _queue(tester);
      await _tap(tester, 'order-pickup-reject');
      await h.orders.create(_order('pickup', status: OrderStatus.cancelled));
      await tester.pumpAndSettle();
      await _tap(tester, 'confirm-reject-order');
      expect(h.orders.calls, 0);
      expect((await h.orders.get('pickup'))!.status, OrderStatus.cancelled);
    },
  );

  testWidgets('listener failure can be retried from the dashboard', (
    tester,
  ) async {
    final h = await _pump(tester, failWatch: true);
    expect(
      find.text(
        'Could not load live orders. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    h.orders.failWatch = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('view-cook-orders')), findsOneWidget);
  });

  testWidgets(
    'unowned direct order link shows missing state; suspension closes the cook queue',
    (tester) async {
      final h = await _pump(tester);
      final context = tester.element(find.byType(CookDashboardScreen));
      GoRouter.of(context).goNamed(
        AppRoutes.cookOrderDetails,
        pathParameters: {'orderId': 'foreign'},
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cook-order-missing')), findsOneWidget);
      expect(find.text('Stuffed Cabbage'), findsNothing);
      await h.vendors.setVerification(
        SeedData.verifiedCookId,
        VerificationStatus.suspended,
      );
      await tester.pumpAndSettle();
      expect(find.text('Your kitchen is suspended'), findsOneWidget);
      expect(find.byType(CookOrderDetailsScreen), findsNothing);
    },
  );

  testWidgets('empty queue has no status buttons', (tester) async {
    final h = await _pump(tester, seed: []);
    await _queue(tester);
    expect(find.text('No new orders yet'), findsOneWidget);
    expect(find.text('Accept order'), findsNothing);
    await _capture(tester, h, 'empty-orders');
  });

  for (final language in ['en', 'ar']) {
    testWidgets(
      '$language queue, details and rejection fit 360px with large text',
      (tester) async {
        final h = await _pump(
          tester,
          language: language,
          large: true,
          width: 360,
        );
        await _queue(tester);
        expect(tester.takeException(), isNull);
        if (language == 'ar') {
          expect(
            Directionality.of(
              tester.element(find.byType(IncomingOrdersScreen)),
            ),
            TextDirection.rtl,
          );
          expect(find.text('جديدة (1)'), findsOneWidget);
        }
        await _capture(tester, h, 'incoming-orders-$language-large');
        await _tap(tester, 'cook-order-details-pickup');
        expect(find.byType(CookOrderDetailsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _capture(tester, h, 'order-details-$language-large');
        await _tap(tester, 'order-pickup-reject');
        expect(tester.takeException(), isNull);
        await _capture(tester, h, 'reject-order-$language-large');
        await _tap(tester, 'keep-order');
      },
    );
  }
}
