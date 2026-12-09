import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/dishes/dish_repository.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/preferences/mock_preferences_repository.dart';
import 'package:tabkha/core/preferences/preferences_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/location_source.dart';
import 'package:tabkha/features/discovery/nearby_cooks_source.dart';
import 'package:tabkha/features/discovery/screens/search_screen.dart';
import 'package:tabkha/features/discovery/search_controller.dart';

// Three cooks near the Cairo default (GPS denied): Om Ahmed 1.2 km,
// Abla 2.4 km, Beit Sitti 8 km. Sara's saved preferences (seed): avoid nuts,
// budget up to 120 EGP, 10 km.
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
);

class _Harness {
  _Harness(this.nearby, this.prefs);
  final MockNearbyCooksSource nearby;
  final MockPreferencesRepository prefs;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  SearchArgs args = const SearchArgs(),
  List<String> preferredTags = const [],
  String language = 'en',
  double scale = 1,
  double width = 390,
  Object? nearbyError,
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
      descEn: 'Green and fresh.',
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
  final prefs = MockPreferencesRepository();
  if (preferredTags.isNotEmpty) {
    final saved = (await prefs.get(SeedData.customer1Id))!;
    await prefs.save(saved.copyWith(preferredTags: preferredTags));
  }
  final nearby = MockNearbyCooksSource([
    _cook('beit', 'Beit Sitti', 8),
    _cook('om', "Om Ahmed's Kitchen", 1.2),
    _cook('abla', "Abla Fadila's Pots", 2.4),
  ])..error = nearbyError;

  final router = GoRouter(
    initialLocation: AppPaths.search,
    routes: [
      GoRoute(
        path: AppPaths.search,
        name: AppRoutes.search,
        builder: (_, _) =>
            SearchScreen(args: args, location: const NoLocationSource()),
      ),
      GoRoute(
        path: AppPaths.dishDetails,
        name: AppRoutes.dishDetails,
        builder: (_, s) => Scaffold(
          appBar: AppBar(title: Text('Dish ${s.pathParameters['dishId']}')),
        ),
      ),
      GoRoute(
        path: AppPaths.cookProfile,
        name: AppRoutes.cookProfile,
        builder: (_, s) => Scaffold(
          appBar: AppBar(
            title: Text('Kitchen ${s.pathParameters['vendorId']}'),
          ),
        ),
      ),
      GoRoute(
        path: AppPaths.preferences,
        name: AppRoutes.preferences,
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('Preferences destination')),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<DishRepository>.value(value: dishes),
        Provider<NearbyCooksSource>.value(value: nearby),
        Provider<VendorStatsRepository>.value(value: stats),
        Provider<PreferencesRepository>.value(value: prefs),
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
  return _Harness(nearby, prefs);
}

Finder _dish(String id) => find.byKey(ValueKey('search-dish-$id'));
Finder _cookCard(String id) => find.byKey(ValueKey('search-cook-$id'));

List<String> _dishOrder(WidgetTester tester, List<String> ids) {
  final present = ids.where((id) => _dish(id).evaluate().isNotEmpty).toList()
    ..sort(
      (x, y) => tester
          .getTopLeft(_dish(x))
          .dy
          .compareTo(tester.getTopLeft(_dish(y)).dy),
    );
  return present;
}

const _all = ['om1', 'abla1', 'beit1'];

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('search-field')), text);
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('search-filters')));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('SearchScreen', () {
    testWidgets(
      'opened directly: filters start from saved limits; dishes nearest first',
      (tester) async {
        await _pump(tester);
        expect(find.text('Search & Filters'), findsOneWidget);
        expect(
          find.text('Filters (2)'),
          findsOneWidget,
          reason: 'nuts + budget up to 120',
        );
        expect(find.text('3 results'), findsOneWidget);
        expect(_dishOrder(tester, _all), ['om1', 'abla1', 'beit1']);
        expect(find.text('95 EGP'), findsOneWidget);
        expect(find.text('4.8 (42)'), findsOneWidget);
      },
    );

    testWidgets(
      'searches names in both languages, tags and kitchens, on both tabs',
      (tester) async {
        await _pump(tester);
        await _type(tester, 'stew');
        expect(_dishOrder(tester, _all), ['beit1']);
        await _type(tester, 'ملوخية');
        expect(_dishOrder(tester, _all), ['om1']);
        await _type(tester, 'traditional');
        expect(_dishOrder(tester, _all), ['abla1']);
        await _type(tester, 'abla');
        expect(_dishOrder(tester, _all), ['abla1']);

        await _type(tester, 'stew');
        await tester.tap(find.text('Cooks'));
        await tester.pumpAndSettle();
        expect(_cookCard('beit'), findsOneWidget);
        expect(_cookCard('om'), findsNothing);

        await tester.tap(find.byKey(const Key('search-clear')));
        await tester.pumpAndSettle();
        expect(find.text('3 results'), findsOneWidget);
      },
    );

    testWidgets('sort by rating and by price', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('search-sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('search-sort-price')));
      await tester.pumpAndSettle();
      expect(find.text('Sort: Lowest price'), findsOneWidget);
      expect(_dishOrder(tester, _all), ['beit1', 'om1', 'abla1']);

      await tester.tap(find.byKey(const Key('search-sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('search-sort-rating')));
      await tester.pumpAndSettle();
      expect(_dishOrder(tester, _all), [
        'abla1',
        'om1',
        'beit1',
      ], reason: 'unrated last');
    });

    testWidgets(
      'filter sheet: N active, live "Show N results", rating, allergens, reset',
      (tester) async {
        await _pump(tester);
        await _openSheet(tester);
        expect(find.text('2 active'), findsOneWidget);
        expect(find.text('Up to 120 EGP'), findsOneWidget);
        expect(find.text('Show 3 results'), findsOneWidget);

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('filter-diet-healthy')),
        );
        expect(find.text('3 active'), findsOneWidget);
        expect(find.text('Show 1 result'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('filter-diet-healthy')),
        );

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('home-allergen-gluten')),
        );
        expect(find.text('Show 2 results'), findsOneWidget);
        expect(find.text('2 excluded'), findsOneWidget);

        await _tapVisible(tester, find.byKey(const ValueKey('filter-star-5')));
        expect(find.text('No results'), findsWidgets);
        await _tapVisible(tester, find.byKey(const ValueKey('filter-star-5')));

        await _tapVisible(tester, find.byKey(const Key('filters-reset')));
        expect(find.text('None active'), findsOneWidget);
        expect(find.text('Any price'), findsOneWidget);
        await _tapVisible(
          tester,
          find.byKey(const Key('filters-show-results')),
        );
        expect(find.text('Filters'), findsOneWidget);
        expect(find.text('3 results'), findsOneWidget);
      },
    );

    testWidgets('price and distance sliders filter after the drag ends', (
      tester,
    ) async {
      await _pump(tester);
      await _openSheet(tester);
      await tester.ensureVisible(
        find.byKey(const Key('filter-distance-slider')),
      );
      await tester.pumpAndSettle();
      // Drag the distance slider all the way down: 1 km keeps only Om Ahmed.
      await tester.drag(
        find.byKey(const Key('filter-distance-slider')),
        const Offset(-2000, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 km'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const Key('filters-show-results')),
          matching: find.text('No results'),
        ),
        findsOneWidget,
      );
      await _tapVisible(tester, find.byKey(const Key('filters-show-results')));
      expect(
        find.byKey(const Key('search-empty')),
        findsOneWidget,
        reason: 'Om Ahmed is 1.2 km away',
      );
      await tester.tap(find.byKey(const Key('search-empty-reset')));
      await tester.pumpAndSettle();
      expect(find.text('3 results'), findsOneWidget);
    });

    testWidgets(
      'empty results offer Reset; taps open dish details and cook profile',
      (tester) async {
        await _pump(tester);
        await _type(tester, 'pizza');
        expect(find.byKey(const Key('search-empty')), findsOneWidget);
        expect(find.text('No results'), findsOneWidget);
        await _type(tester, '');
        await tester.tap(_dish('om1'));
        await tester.pumpAndSettle();
        expect(find.text('Dish om1'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cooks'));
        await tester.pumpAndSettle();
        await tester.tap(_cookCard('abla'));
        await tester.pumpAndSettle();
        expect(find.text('Kitchen abla'), findsOneWidget);
      },
    );

    testWidgets("opened from Home: uses Home's filters and opens the sheet", (
      tester,
    ) async {
      await _pump(
        tester,
        args: const SearchArgs(
          filters: HomeFilters(diet: 'healthy'),
          openFilters: true,
        ),
      );
      expect(
        find.text('Show 1 result'),
        findsOneWidget,
        reason: "Home's diet, not saved prefs",
      );
      expect(find.text('1 active'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('filters-show-results')));
      expect(_dishOrder(tester, _all), ['om1']);
    });

    testWidgets('"I prefer" tags mark matches without filtering', (
      tester,
    ) async {
      await _pump(tester, preferredTags: ['healthy']);
      expect(find.text('3 results'), findsOneWidget);
      expect(find.byKey(const ValueKey('taste-om1')), findsOneWidget);
      expect(find.byKey(const ValueKey('taste-beit1')), findsNothing);
      expect(find.text('Matches your taste'), findsOneWidget);
    });

    testWidgets('the sheet links to Preferences', (tester) async {
      await _pump(tester);
      await _openSheet(tester);
      await _tapVisible(
        tester,
        find.byKey(const Key('filters-open-preferences')),
      );
      expect(find.text('Preferences destination'), findsOneWidget);
    });

    testWidgets('error state retries', (tester) async {
      final h = await _pump(tester, nearbyError: StateError('offline'));
      expect(find.byKey(const Key('search-error')), findsOneWidget);
      h.nearby.error = null;
      await tester.tap(find.byKey(const Key('search-retry')));
      await tester.pumpAndSettle();
      expect(find.text('3 results'), findsOneWidget);
    });

    testWidgets('Arabic, RTL, 1.3x text at 360px: results and sheet fit', (
      tester,
    ) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(find.text('البحث والفلاتر'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(const Key('search-list')))),
        TextDirection.rtl,
      );
      expect(find.text('ملوخية بالأرز'), findsOneWidget);
      await tester.tap(find.text('الطباخون'));
      await tester.pumpAndSettle();
      await _openSheet(tester);
      await tester.ensureVisible(
        find.byKey(const Key('filter-distance-slider')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
