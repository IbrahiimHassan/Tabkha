import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/orders/order_repository.dart';
import 'package:tabkha/core/reviews/mock_review_repository.dart';
import 'package:tabkha/core/reviews/review_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/discovery/kitchen_source.dart';
import 'package:tabkha/features/reviews/order_rated_marker.dart';
import 'package:tabkha/features/reviews/screens/rate_order_screen.dart';
import 'package:tabkha/features/reviews/widgets/rate_order_entry.dart';

const _sara = SeedData.customer1Id;
const _umm = SeedData.verifiedCookId;
final _deliveredAt = DateTime(2026, 12, 7, 18, 58);

Order _order(String id, OrderStatus status, {String customerId = _sara}) {
  final placedAt = DateTime(2026, 12, 7, 12);
  return Order(
    id: id,
    customerId: customerId,
    vendorId: _umm,
    items: const [
      OrderItem(
        dishId: 'dish_1',
        name: 'Stuffed Cabbage',
        price: 90,
        quantity: 2,
      ),
      OrderItem(dishId: 'dish_3', name: 'Koshari', price: 45, quantity: 1),
    ],
    subtotal: 225,
    commission: 22.5,
    total: 225,
    status: status,
    statusHistory: [
      StatusEntry(status: OrderStatus.placed, at: placedAt, by: customerId),
      if (status == OrderStatus.delivered || status == OrderStatus.rated)
        StatusEntry(status: OrderStatus.delivered, at: _deliveredAt, by: _umm),
      if (status == OrderStatus.rated)
        StatusEntry(
          status: OrderStatus.rated,
          at: _deliveredAt,
          by: customerId,
        ),
      if (status == OrderStatus.preparing)
        StatusEntry(status: OrderStatus.preparing, at: placedAt, by: _umm),
    ],
    createdAt: placedAt,
    updatedAt: placedAt,
  );
}

class _FailingReviews extends MockReviewRepository {
  @override
  Future<void> create(Review review) async =>
      throw StateError('permission-denied');
}

class _Harness {
  _Harness(this.orders, this.reviews);
  final LocalOrderRepository orders;
  final MockReviewRepository reviews;
}

/// Opens the rate screen for [orderId] from a start page that records what
/// it pops with. [entryFor] instead shows RateOrderEntry for that order.
Future<_Harness> _pump(
  WidgetTester tester, {
  String orderId = 'ord1042',
  String? entryFor,
  MockReviewRepository? reviews,
  List<Object?>? popped,
  String language = 'en',
  double scale = 1,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 2, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final authRepo = MockAuthRepository(seeded: true);
  await authRepo.signIn('sara@tabkha.test', 'password123');
  final auth = AuthController(
    authRepo,
    MockUserRepository(),
    MockVendorRepository(),
  );
  addTearDown(auth.dispose);
  while (!auth.session.isSignedIn) {
    await tester.pump();
  }
  final orders = LocalOrderRepository();
  addTearDown(orders.dispose);
  for (final o in [
    _order('ord1042', OrderStatus.delivered),
    _order('ordprep', OrderStatus.preparing),
    _order('ordother', OrderStatus.delivered, customerId: SeedData.customer2Id),
    _order('order_3', OrderStatus.delivered), // the seed review is for this one
  ]) {
    await orders.create(o);
  }
  final reviewRepo = reviews ?? MockReviewRepository();

  final router = GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(
        path: '/start',
        builder: (context, _) => Scaffold(
          body: ListView(
            children: [
              if (entryFor != null)
                FutureBuilder<Order?>(
                  future: orders.get(entryFor),
                  builder: (_, s) => s.data == null
                      ? const SizedBox()
                      : RateOrderEntry(order: s.data!),
                )
              else
                TextButton(
                  onPressed: () async {
                    final r = await context.pushNamed<bool>(
                      AppRoutes.rateOrder,
                      pathParameters: {'orderId': orderId},
                    );
                    popped?.add(r);
                  },
                  child: const Text('Open rate'),
                ),
            ],
          ),
        ),
      ),
      GoRoute(
        path: AppPaths.rateOrder,
        name: AppRoutes.rateOrder,
        builder: (_, s) =>
            RateOrderScreen(orderId: s.pathParameters['orderId']!),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<OrderRepository>.value(value: orders),
        Provider<ReviewRepository>.value(value: reviewRepo),
        Provider<KitchenSource>.value(
          value: VendorKitchenSource(MockVendorRepository()),
        ),
        Provider<OrderRatedMarker>.value(value: LocalOrderRatedMarker(orders)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(useGoogleFonts: false),
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (entryFor == null) {
    await tester.tap(find.text('Open rate'));
    await tester.pumpAndSettle();
  }
  return _Harness(orders, reviewRepo);
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

ButtonStyleButton _submit(WidgetTester tester) =>
    tester.widget<ButtonStyleButton>(find.byKey(const Key('rate-submit')));

void main() {
  group('RateOrderScreen', () {
    testWidgets(
      'form: header, stars with label, chips, comment; submit needs a star',
      (tester) async {
        await _pump(tester);
        expect(find.text('Rate Order'), findsOneWidget);
        expect(find.text("Umm Karim's Kitchen"), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);
        expect(find.textContaining('Order #RD1042'), findsOneWidget);
        expect(
          find.textContaining('3 items (Stuffed Cabbage, Koshari)'),
          findsOneWidget,
        );
        expect(find.textContaining('Delivered Dec 7, 2026'), findsOneWidget);
        expect(find.text('How was your meal?'), findsOneWidget);
        expect(find.text('Tap a star to rate'), findsOneWidget);
        expect(_submit(tester).onPressed, isNull);

        await tester.tap(find.byKey(const ValueKey('rate-star-4')));
        await tester.pumpAndSettle();
        expect(find.text('Very good (4/5)'), findsOneWidget);
        expect(_submit(tester).onPressed, isNotNull);
        await tester.tap(find.byKey(const ValueKey('rate-star-2')));
        await tester.pumpAndSettle();
        expect(find.text('Fair (2/5)'), findsOneWidget);
        for (final k in [
          'tasty',
          'on_time',
          'good_portion',
          'fresh',
          'well_packed',
        ]) {
          expect(find.byKey(ValueKey('rate-chip-$k')), findsOneWidget);
        }
        expect(find.text('Public feedback'), findsOneWidget);
        expect(
          find.text(
            "Your honest feedback helps Umm Karim's Kitchen and your neighbors.",
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'submit saves exactly one review, shows thanks, marks the order rated (MOCK)',
      (tester) async {
        final popped = <Object?>[];
        final h = await _pump(tester, popped: popped);
        await tester.tap(find.byKey(const ValueKey('rate-star-4')));
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('rate-chip-on_time')),
        );
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('rate-chip-tasty')),
        );
        await tester.enterText(
          find.byKey(const Key('rate-comment')),
          '  Authentic home taste.  ',
        );
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.byKey(const Key('rate-submit')));

        expect(find.text('Thank you for your review!'), findsOneWidget);
        expect(
          find.text(
            'Your review has been published and helps the Tabkha community grow.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Baladi'), findsNothing);

        final saved = (await h.reviews.get('ord1042'))!;
        expect(
          (
            saved.id,
            saved.orderId,
            saved.customerId,
            saved.vendorId,
            saved.rating,
            saved.comment,
            saved.customerName,
          ),
          (
            'ord1042',
            'ord1042',
            _sara,
            _umm,
            4,
            'Authentic home taste.',
            'Sara',
          ),
        );
        expect(saved.highlights, [
          'tasty',
          'on_time',
        ], reason: 'fixed key order');

        final order = (await h.orders.get('ord1042'))!;
        expect(order.status, OrderStatus.rated);
        expect(order.statusHistory.last.status, OrderStatus.rated);
        expect(order.statusHistory.last.by, _sara);

        await tester.tap(find.byKey(const Key('rate-done')));
        await tester.pumpAndSettle();
        expect(popped, [true]);
      },
    );

    testWidgets('the comment is capped at 300 characters', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('rate-star-5')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rate-comment')), 'a' * 350);
      await tester.pumpAndSettle();
      expect(find.text('300/300'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('rate-submit')));
      expect((await h.reviews.get('ord1042'))!.comment.length, 300);
    });

    testWidgets('not delivered yet: blocked', (tester) async {
      await _pump(tester, orderId: 'ordprep');
      expect(find.byKey(const Key('rate-not-delivered')), findsOneWidget);
      expect(
        find.text('You can rate this order once it\'s delivered.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('rate-submit')), findsNothing);
    });

    testWidgets("another customer's order, or no order: blocked", (
      tester,
    ) async {
      await _pump(tester, orderId: 'ordother');
      expect(find.byKey(const Key('rate-not-yours')), findsOneWidget);
      expect(find.byKey(const Key('rate-submit')), findsNothing);
    });

    testWidgets('a missing order is blocked too', (tester) async {
      await _pump(tester, orderId: 'nope');
      expect(find.byKey(const Key('rate-not-yours')), findsOneWidget);
    });

    testWidgets('already reviewed: read-only, no submit, no edit', (
      tester,
    ) async {
      await _pump(tester, orderId: 'order_3');
      expect(find.byKey(const Key('rate-reviewed')), findsOneWidget);
      expect(find.text('You reviewed this order'), findsOneWidget);
      expect(find.text('Excellent (5/5)'), findsOneWidget);
      expect(find.text('“Delicious and arrived hot.”'), findsOneWidget);
      expect(find.byKey(const Key('rate-submit')), findsNothing);
      expect(find.byKey(const ValueKey('rate-star-1')), findsNothing);
      expect(find.textContaining('Edit'), findsNothing);
    });

    testWidgets('a failed submit keeps the form with a message', (
      tester,
    ) async {
      await _pump(tester, reviews: _FailingReviews());
      await tester.tap(find.byKey(const ValueKey('rate-star-3')));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.byKey(const Key('rate-submit')));
      expect(find.byKey(const Key('rate-submit-failed')), findsOneWidget);
      expect(find.text('Thank you for your review!'), findsNothing);
      expect(_submit(tester).onPressed, isNotNull, reason: 'can try again');
    });

    testWidgets('Arabic, RTL, 1.3x text at 360px: form and thanks fit', (
      tester,
    ) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(find.text('تقييم الطلب'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(const Key('rate-list')))),
        TextDirection.rtl,
      );
      await tester.tap(find.byKey(const ValueKey('rate-star-4')));
      await tester.pumpAndSettle();
      expect(find.text('جيد جدًا (4/5)'), findsOneWidget);
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('rate-chip-well_packed')),
      );
      await _tapVisible(tester, find.byKey(const Key('rate-submit')));
      expect(find.text('شكرًا على تقييمك!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('RateOrderEntry (on order tracking)', () {
    testWidgets(
      'delivered and not reviewed: "Rate this order" opens the rate screen',
      (tester) async {
        await _pump(tester, entryFor: 'ord1042');
        expect(find.byKey(const Key('rate-order-entry')), findsOneWidget);
        await tester.tap(find.byKey(const Key('rate-order-entry')));
        await tester.pumpAndSettle();
        expect(find.text('How was your meal?'), findsOneWidget);
      },
    );

    testWidgets('already reviewed: "You rated this order" with the stars', (
      tester,
    ) async {
      await _pump(tester, entryFor: 'order_3');
      expect(find.byKey(const Key('rate-order-done')), findsOneWidget);
      expect(find.text('You rated this order'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.byKey(const Key('rate-order-entry')), findsNothing);
    });

    testWidgets('not delivered: nothing is shown', (tester) async {
      await _pump(tester, entryFor: 'ordprep');
      expect(find.byKey(const Key('rate-order-entry')), findsNothing);
      expect(find.byKey(const Key('rate-order-done')), findsNothing);
    });
  });
}
