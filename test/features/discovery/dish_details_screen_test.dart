import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/dishes/dish_repository.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/discovery/dish_details_controller.dart';
import 'package:tabkha/features/discovery/kitchen_source.dart';
import 'package:tabkha/features/discovery/screens/dish_details_screen.dart';

// Seed: dish_1 Stuffed Cabbage (90, no allergens), dish_3 Koshari (45, gluten),
// dish_4 Basbousa (unavailable), dish_5 from the pending cook. Umm Karim's
// cutoff is 17:00.
final _noon = DateTime(2026, 12, 5, 12);

class _FailingKitchens implements KitchenSource {
  bool fail = true;
  final _inner = VendorKitchenSource(MockVendorRepository());
  @override
  Future<Vendor?> fetch(String vendorId) async {
    if (fail) throw StateError('offline');
    return _inner.fetch(vendorId);
  }
}

class _Harness {
  _Harness(this.cart, this.router);
  final CartController cart;
  final GoRouter router;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String dishId = 'dish_3',
  String? startAtProfile,
  DateTime? now,
  KitchenSource? kitchens,
  List<Dish> extraDishes = const [],
  String language = 'en',
  double scale = 1,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 2, 1800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final cart = CartController(storage: MemoryCartStorage());
  addTearDown(cart.dispose);
  await cart.setCustomer(SeedData.customer1Id);
  final dishes = MockDishRepository();
  for (final d in extraDishes) {
    await dishes.create(d);
  }

  final router = GoRouter(
    initialLocation: startAtProfile != null
        ? '/kitchen/$startAtProfile'
        : '/dish/$dishId',
    routes: [
      GoRoute(
        path: AppPaths.dishDetails,
        name: AppRoutes.dishDetails,
        builder: (_, s) => DishDetailsScreen(
          dishId: s.pathParameters['dishId']!,
          fromVendorId: s.extra is FromCookProfile
              ? (s.extra as FromCookProfile).vendorId
              : null,
          now: () => now ?? _noon,
        ),
      ),
      GoRoute(
        path: AppPaths.cookProfile,
        name: AppRoutes.cookProfile,
        builder: (context, s) {
          final id = s.pathParameters['vendorId']!;
          return Scaffold(
            body: Column(
              children: [
                Text('Kitchen $id'),
                TextButton(
                  onPressed: () => context.pushNamed(
                    AppRoutes.dishDetails,
                    pathParameters: {'dishId': dishId},
                    extra: FromCookProfile(id),
                  ),
                  child: const Text('Open dish'),
                ),
              ],
            ),
          );
        },
      ),
      GoRoute(
        path: AppPaths.cart,
        name: AppRoutes.cart,
        builder: (_, _) => const Scaffold(body: Text('Cart destination')),
      ),
      GoRoute(
        path: AppPaths.customerHome,
        name: AppRoutes.customerHome,
        builder: (_, _) => const Scaffold(body: Text('Home destination')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: cart),
        Provider<KitchenSource>.value(
          value: kitchens ?? VendorKitchenSource(MockVendorRepository()),
        ),
        Provider<DishRepository>.value(value: dishes),
        Provider<VendorStatsRepository>.value(
          value: MockVendorStatsRepository(),
        ),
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
  return _Harness(cart, router);
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _tapPlus(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byKey(const Key('dish-qty-plus')));
    await tester.pump();
  }
}

int _cartQty(CartController cart, String dishId) =>
    cart.state.items.where((i) => i.dish.id == dishId).firstOrNull?.quantity ??
    0;

void main() {
  group('DishDetailsScreen', () {
    testWidgets(
      'loaded: title in both languages, price, servings, rating, cook, tags, allergens',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await _pump(tester);

        expect(find.text('Dish details'), findsOneWidget);
        expect(find.text('Koshari'), findsOneWidget);
        expect(find.text('كشري'), findsOneWidget);
        expect(find.text('45 EGP'), findsOneWidget);
        expect(find.text('1 serving'), findsOneWidget);
        expect(
          find.text('5 (1)'),
          findsOneWidget,
          reason: "the cook's rating; dishes have none",
        );
        expect(find.text('Classic koshari.'), findsOneWidget);

        await _scrollTo(tester, find.byKey(const Key('dish-allergens')));
        expect(find.text("Umm Karim's Kitchen"), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);
        expect(find.text('Maadi, Cairo'), findsOneWidget);
        expect(find.text('UK'), findsOneWidget);
        expect(find.text('Vegan'), findsOneWidget);
        expect(find.text('Budget'), findsOneWidget);
        expect(find.text('Allergen notice'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('dish-allergen-gluten')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('Contains Gluten')),
          findsOneWidget,
        );
        expect(find.text('The cook listed no allergens.'), findsNothing);
        expect(find.text('Add to cart • 45 EGP'), findsOneWidget);
        expect(find.byKey(const Key('dish-sold-out')), findsNothing);
        semantics.dispose();
      },
    );

    testWidgets('a dish without allergens says so', (tester) async {
      await _pump(tester, dishId: 'dish_1');
      await _scrollTo(tester, find.byKey(const Key('dish-allergens')));
      expect(find.text('The cook listed no allergens.'), findsOneWidget);
      expect(find.text('محشي كرنب'), findsOneWidget);
    });

    for (final (label, id, extra) in [
      ('unavailable dish', 'dish_4', <Dish>[]),
      ('dish of a pending cook', 'dish_5', <Dish>[]),
      ('missing dish', 'no_such_dish', <Dish>[]),
      (
        'dish whose cook is suspended',
        'dish_s',
        [
          const Dish(
            id: 'dish_s',
            vendorId: SeedData.suspendedCookId,
            vendorVerified: true,
            titleAr: 'ط',
            titleEn: 'Lunch box',
            price: 70,
          ),
        ],
      ),
    ]) {
      testWidgets('$label shows "Dish unavailable"', (tester) async {
        await _pump(tester, dishId: id, extraDishes: extra);
        expect(find.byKey(const Key('dish-unavailable')), findsOneWidget);
        expect(find.text('Dish unavailable'), findsOneWidget);
        expect(find.byKey(const Key('dish-add')), findsNothing);
        expect(find.byKey(const Key('dish-error')), findsNothing);
      });
    }

    testWidgets('after the cutoff: sold out, stepper and button disabled', (
      tester,
    ) async {
      final h = await _pump(tester, now: DateTime(2026, 12, 5, 17, 30));
      await _scrollTo(tester, find.byKey(const Key('dish-sold-out')));
      expect(find.text('Closed for today, order tomorrow'), findsOneWidget);
      expect(find.text('Sold out for today'), findsNWidgets(2));
      expect(
        tester
            .widget<ButtonStyleButton>(find.byKey(const Key('dish-add')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('dish-qty-plus')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('dish-qty-minus')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('dish-add')));
      await tester.pumpAndSettle();
      expect(h.cart.state.isEmpty, isTrue);
    });

    testWidgets(
      'quantity stepper and add to cart, adding to what is already in the cart',
      (tester) async {
        final h = await _pump(tester);
        expect(find.byKey(const Key('dish-qty')), findsOneWidget);
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('dish-qty-minus')))
              .onPressed,
          isNull,
          reason: 'cannot go below 1',
        );

        await _tapPlus(tester, 3);
        await tester.tap(find.byKey(const Key('dish-qty-minus')));
        await tester.pump();
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Add to cart • 135 EGP'), findsOneWidget);

        await tester.tap(find.byKey(const Key('dish-add')));
        await tester.pumpAndSettle();
        expect(_cartQty(h.cart, 'dish_3'), 3);
        expect(h.cart.state.vendor!.uid, SeedData.verifiedCookId);
        expect(find.text('3 × Koshari added to cart'), findsOneWidget);

        // Again with 3: quantities add up.
        await tester.tap(find.byKey(const Key('dish-add')));
        await tester.pumpAndSettle();
        expect(_cartQty(h.cart, 'dish_3'), 6);

        // The snackbar's View cart action opens the cart.
        await tester.tap(find.text('View cart'));
        await tester.pumpAndSettle();
        expect(find.text('Cart destination'), findsOneWidget);
      },
    );

    testWidgets('adding past the cart limit stops at 99 and says so', (
      tester,
    ) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(const Key('dish-add')));
      await tester.pumpAndSettle();
      await h.cart.setQuantity('dish_3', 97);
      await _tapPlus(tester, 4);
      await tester.tap(find.byKey(const Key('dish-add')));
      await tester.pumpAndSettle();
      expect(_cartQty(h.cart, 'dish_3'), 99);
      expect(
        find.text("You've reached the limit for this dish"),
        findsOneWidget,
      );
    });

    testWidgets('cook card opens a new cook profile when not coming from one', (
      tester,
    ) async {
      final h = await _pump(tester);
      await _scrollTo(tester, find.byKey(const Key('dish-cook-card')));
      await tester.tap(find.byKey(const Key('dish-cook-card')));
      await tester.pumpAndSettle();
      expect(find.text('Kitchen ${SeedData.verifiedCookId}'), findsOneWidget);
      expect(h.router.canPop(), isTrue, reason: 'the dish is still underneath');
    });

    testWidgets('cook card goes back to the profile it came from', (
      tester,
    ) async {
      final h = await _pump(tester, startAtProfile: SeedData.verifiedCookId);
      await tester.tap(find.text('Open dish'));
      await tester.pumpAndSettle();
      expect(find.byType(DishDetailsScreen), findsOneWidget);
      await _scrollTo(tester, find.byKey(const Key('dish-cook-card')));
      await tester.tap(find.byKey(const Key('dish-cook-card')));
      await tester.pumpAndSettle();
      expect(find.byType(DishDetailsScreen), findsNothing);
      expect(find.text('Kitchen ${SeedData.verifiedCookId}'), findsOneWidget);
      expect(
        h.router.canPop(),
        isFalse,
        reason: 'no second profile was stacked',
      );
    });

    testWidgets('load error shows retry, which recovers', (tester) async {
      final kitchens = _FailingKitchens();
      await _pump(tester, kitchens: kitchens);
      expect(find.byKey(const Key('dish-error')), findsOneWidget);
      kitchens.fail = false;
      await tester.tap(find.byKey(const Key('dish-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Koshari'), findsOneWidget);
    });

    testWidgets('Arabic, RTL, 1.3x text at 360px: no overflow', (tester) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(find.text('تفاصيل الطبق'), findsOneWidget);
      expect(find.text('كشري'), findsOneWidget);
      expect(find.byKey(const Key('dish-other-title')), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(const Key('dish-list')))),
        TextDirection.rtl,
      );
      await _scrollTo(tester, find.byKey(const Key('dish-allergens')));
      await _tapPlus(tester, 2);
      expect(tester.takeException(), isNull);

      // The sold-out variant too.
      await _pump(
        tester,
        language: 'ar',
        scale: 1.3,
        width: 360,
        now: DateTime(2026, 12, 5, 18),
      );
      await _scrollTo(tester, find.byKey(const Key('dish-sold-out')));
      expect(tester.takeException(), isNull);
    });
  });
}
