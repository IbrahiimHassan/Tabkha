import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/dishes/dish_repository.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/recommendations/mock_recommendation_repository.dart';
import 'package:tabkha/core/recommendations/recommendation_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/location_source.dart';
import 'package:tabkha/features/discovery/nearby_cooks_source.dart';
import 'package:tabkha/features/discovery/recommendation_refresher.dart';
import 'package:tabkha/features/discovery/search_controller.dart';

import 'package:tabkha/features/discovery/screens/customer_home_screen.dart';

/// What Home passed to the Search route in the last navigation.
SearchArgs? lastSearchArgs;

/// Degrees of longitude per km at Cairo's latitude.
const _degPerKm = 1 / (111.19 * 0.8657);

Vendor _cook(String uid, String name, double km) => Vendor(
  uid: uid,
  kitchenName: name,
  bio: '',
  address: '',
  geo: GeoData(
    lat: kCairoDefault.lat,
    lng: kCairoDefault.lng + km * _degPerKm,
    geohash: '',
  ),
  verificationStatus: VerificationStatus.verified,
  isVerified: true,
  dailyCapacity: 8,
);

/// Wraps the mock query so a test can hold the first answer back.
class _GatedSource implements NearbyCooksSource {
  _GatedSource(this.inner);
  final MockNearbyCooksSource inner;
  Completer<void>? gate;

  @override
  Future<NearbyResult> fetch(GeoPoint2 center, double radiusKm) async {
    await gate?.future;
    return inner.fetch(center, radiusKm);
  }
}

class _Harness {
  _Harness(this.nearby, this.source);
  final MockNearbyCooksSource nearby;
  final _GatedSource source;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  List<Vendor>? cooks,
  String language = 'en',
  double scale = 1,
  double width = 390,
  bool holdFirstLoad = false,
  bool withRecommendation = true,
  RecommendationRefresher? refresher,
  DateTime? recommendationGeneratedAt,
}) async {
  tester.view.physicalSize = Size(width * 2, 1800);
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
  if (!auth.session.isSignedIn) {
    final signedIn = Completer<void>();
    void check() {
      if (auth.session.isSignedIn && !signedIn.isCompleted) signedIn.complete();
    }

    auth.addListener(check);
    await signedIn.future;
    auth.removeListener(check);
  }

  final cart = CartController(storage: MemoryCartStorage());
  addTearDown(cart.dispose);
  await cart.setCustomer(SeedData.customer1Id);

  final dishes = MockDishRepository();
  for (final d in [
    const Dish(
      id: 'om1',
      vendorId: 'om',
      vendorVerified: true,
      titleAr: 'ملوخية بالأرز',
      titleEn: 'Molokhia with Rice',
      price: 95,
      tags: ['healthy'],
    ),
    const Dish(
      id: 'abla1',
      vendorId: 'abla',
      vendorVerified: true,
      titleAr: 'مكرونة بالبشاميل',
      titleEn: 'Baked Pasta',
      price: 120,
      tags: ['traditional'],
      allergens: ['gluten', 'dairy'],
    ),
    const Dish(
      id: 'beit1',
      vendorId: 'beit',
      vendorVerified: true,
      titleAr: 'طاجن لحمة',
      titleEn: 'Beef Stew',
      price: 80,
      tags: ['comfort'],
    ),
  ]) {
    await dishes.create(d);
  }
  final stats = MockVendorStatsRepository();
  await stats.upsert(
    const VendorStats(vendorId: 'om', ratingAvg: 4.8, ratingCount: 42),
  );
  await stats.upsert(
    const VendorStats(vendorId: 'abla', ratingAvg: 4.9, ratingCount: 88),
  );
  final recs = MockRecommendationRepository();
  // Replaces the seeded ranking; an empty ranking means "nothing cached yet".
  await recs.save(
    Recommendation(
      uid: SeedData.customer1Id,
      generatedAt: recommendationGeneratedAt ?? DateTime(2026, 12, 4),
      ranking: [
        if (withRecommendation)
          const RankedDish(dishId: 'om1', reason: 'Because you like low-carb'),
      ],
    ),
  );

  final nearby = MockNearbyCooksSource(
    cooks ??
        [
          _cook('beit', 'Beit Sitti', 8),
          _cook('om', "Om Ahmed's Kitchen", 1.2),
          _cook('abla', "Abla Fadila's Pots", 2.4),
        ],
  );
  final source = _GatedSource(nearby);
  if (holdFirstLoad) source.gate = Completer<void>();

  final router = GoRouter(
    initialLocation: AppPaths.customerHome,
    routes: [
      GoRoute(
        path: AppPaths.customerHome,
        name: AppRoutes.customerHome,
        builder: (_, _) =>
            const CustomerHomeScreen(location: NoLocationSource()),
      ),
      GoRoute(
        path: AppPaths.cookProfile,
        name: AppRoutes.cookProfile,
        builder: (_, s) =>
            Scaffold(body: Text('Kitchen ${s.pathParameters['vendorId']}')),
      ),
      GoRoute(
        path: AppPaths.cart,
        name: AppRoutes.cart,
        builder: (_, _) => const Scaffold(body: Text('Cart destination')),
      ),
      GoRoute(
        path: AppPaths.search,
        name: AppRoutes.search,
        builder: (_, s) {
          lastSearchArgs = s.extra as SearchArgs?;
          return Scaffold(
            appBar: AppBar(title: const Text('Search destination')),
          );
        },
      ),
      GoRoute(
        path: AppPaths.preferences,
        name: AppRoutes.preferences,
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('Preferences destination')),
        ),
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
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: cart),
        Provider<DishRepository>.value(value: dishes),
        Provider<NearbyCooksSource>.value(value: source),
        Provider<VendorStatsRepository>.value(value: stats),
        Provider<RecommendationRepository>.value(value: recs),
        if (refresher != null)
          Provider<RecommendationRefresher>.value(value: refresher),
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
  if (!holdFirstLoad) await tester.pumpAndSettle();
  return _Harness(nearby, source);
}

double _top(WidgetTester tester, String uid) =>
    tester.getTopLeft(find.byKey(ValueKey('home-cook-$uid'))).dy;

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CustomerHomeScreen', () {
    testWidgets(
      'GPS denied: Cairo fallback, cooks by distance, For You, filters, search and tap through',
      (tester) async {
        await _pump(tester);

        expect(
          find.descendant(of: find.byType(AppBar), matching: find.text('Home')),
          findsOneWidget,
        );
        expect(find.text('Hello Sara'), findsOneWidget);
        // The old location pill is gone: refreshing is pull-down only.
        expect(find.text('Cairo (default)'), findsNothing);
        expect(find.byKey(const Key('home-location')), findsNothing);
        expect(find.byKey(const Key('home-notifications')), findsNothing);
        expect(find.byKey(const Key('home-order-history')), findsNothing);

        // For You reads the cached ranking.
        expect(find.text('Molokhia with Rice'), findsOneWidget);
        expect(find.text('Because you like low-carb'), findsOneWidget);
        expect(find.text('95 EGP'), findsOneWidget);

        // Nearest first.
        await _scrollTo(tester, find.byKey(const ValueKey('home-cook-beit')));
        expect(_top(tester, 'om'), lessThan(_top(tester, 'abla')));
        expect(_top(tester, 'abla'), lessThan(_top(tester, 'beit')));
        expect(find.text('4.8 (42)'), findsOneWidget);
        expect(find.text('1.2 km'), findsOneWidget);
        expect(
          find.text('New'),
          findsOneWidget,
          reason: 'Beit Sitti has no ratings yet',
        );
        expect(find.text('Up to 8 orders a day'), findsNWidgets(3));
        expect(find.text('Verified'), findsNWidgets(3));

        // Allergen chip: excluding gluten hides Abla's only dish.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('home-chip-allergens')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-allergen-gluten')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('home-filters-done')));
        await tester.pumpAndSettle();
        expect(find.text('No Gluten'), findsOneWidget);
        expect(find.byKey(const ValueKey('home-cook-abla')), findsNothing);
        expect(find.byKey(const ValueKey('home-cook-om')), findsOneWidget);

        // The search field opens Search (AL-5) with Home's filters.
        await tester.tap(find.byKey(const Key('home-search')));
        await tester.pumpAndSettle();
        expect(find.text('Search destination'), findsOneWidget);
        expect(lastSearchArgs!.filters!.avoidAllergens, {'gluten'});
        expect(lastSearchArgs!.openFilters, isFalse);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Tapping a cook opens their profile.
        await _scrollTo(tester, find.byKey(const ValueKey('home-cook-beit')));
        await tester.tap(find.byKey(const ValueKey('home-cook-beit')));
        await tester.pumpAndSettle();
        expect(find.text('Kitchen beit'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AL-10: Home never waits on the recommendation refresh; the cached row shows',
      (tester) async {
        final pending = _PendingRefresher();
        await _pump(
          tester,
          refresher: pending,
          recommendationGeneratedAt: DateTime(2000),
        );
        // pumpAndSettle finished while the call is still running.
        expect(pending.calls, 1);
        expect(pending.done, isFalse);
        expect(find.byKey(const Key('home-loading')), findsNothing);
        expect(find.byKey(const ValueKey('home-cook-om')), findsOneWidget);
        expect(find.text('Molokhia with Rice'), findsOneWidget);
        expect(find.text('Because you like low-carb'), findsOneWidget);
      },
    );

    testWidgets('AL-10: a fresh cached ranking is not refreshed', (
      tester,
    ) async {
      final pending = _PendingRefresher();
      await _pump(
        tester,
        refresher: pending,
        recommendationGeneratedAt: DateTime.now(),
      );
      expect(pending.calls, 0);
      expect(find.text('Molokhia with Rice'), findsOneWidget);
    });

    testWidgets('shows a skeleton while loading', (tester) async {
      final h = await _pump(tester, holdFirstLoad: true);
      await tester.pump();
      expect(find.byKey(const Key('home-loading')), findsOneWidget);
      h.source.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-loading')), findsNothing);
      expect(find.byKey(const ValueKey('home-cook-om')), findsOneWidget);
    });

    testWidgets('empty state widens the distance until a cook appears', (
      tester,
    ) async {
      await _pump(
        tester,
        cooks: [_cook('far', 'Far Kitchen', 12)],
        withRecommendation: false,
      );
      await _scrollTo(tester, find.byKey(const Key('home-empty')));
      expect(find.text('No verified cooks nearby'), findsOneWidget);
      expect(
        find.byKey(const Key('home-for-you-empty')),
        findsOneWidget,
        reason: 'no cached recommendations yet',
      );

      await tester.tap(find.byKey(const Key('home-widen')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-empty')), findsNothing);
      expect(find.byKey(const ValueKey('home-cook-far')), findsOneWidget);
      expect(find.text('Within 15 km'), findsOneWidget);
    });

    testWidgets(
      'error state retries; a failed refresh keeps the list and shows offline',
      (tester) async {
        final h = await _pump(tester, holdFirstLoad: true);
        h.nearby.error = StateError('offline');
        h.source.gate!.complete();
        await tester.pumpAndSettle();
        await _scrollTo(tester, find.byKey(const Key('home-error')));
        expect(find.text('Something went wrong'), findsOneWidget);

        h.nearby.error = null;
        await tester.tap(find.byKey(const Key('home-retry')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('home-error')), findsNothing);
        expect(find.byKey(const Key('home-offline-banner')), findsNothing);

        h.nearby.error = StateError('offline');
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
        await tester.pumpAndSettle();
        await tester.fling(find.byKey(const Key('home-list')), const Offset(0, 400), 1000);
        await tester.pumpAndSettle();
        expect(find.text('No connection, showing saved menus'), findsOneWidget);
        await _scrollTo(tester, find.byKey(const ValueKey('home-cook-om')));
        expect(find.byKey(const ValueKey('home-cook-om')), findsOneWidget);
      },
    );

    testWidgets('Arabic, RTL and large text lay out without overflow', (
      tester,
    ) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('الرئيسية'),
        ),
        findsOneWidget,
      );
      expect(find.text('أهلًا Sara'), findsOneWidget);
      expect(find.text('ملوخية بالأرز'), findsOneWidget);
      final dir = Directionality.of(
        tester.element(find.byKey(const Key('home-list'))),
      );
      expect(dir, TextDirection.rtl);
      await _scrollTo(tester, find.byKey(const ValueKey('home-cook-beit')));
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      // Every filter section of the shared sheet, in Arabic at 1.3x.
      await tester.tap(find.byKey(const Key('home-chip-diet')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the filter button opens Search with its filter sheet', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('home-all-filters')));
      await tester.pumpAndSettle();
      expect(find.text('Search destination'), findsOneWidget);
      expect(lastSearchArgs!.openFilters, isTrue);
    });

    testWidgets('Personalize opens Preferences', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('home-personalize')));
      await tester.pumpAndSettle();
      expect(find.text('Preferences destination'), findsOneWidget);
    });
  });
}

/// A backend call that never finishes during the test.
class _PendingRefresher implements RecommendationRefresher {
  int calls = 0;
  bool done = false;
  final _never = Completer<void>();

  @override
  Future<void> refresh(GeoPoint2 here) async {
    calls++;
    await _never.future;
    done = true;
  }
}
