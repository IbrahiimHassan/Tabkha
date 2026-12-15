import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/dishes/dish_repository.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/reviews/mock_review_repository.dart';
import 'package:tabkha/core/reviews/review_repository.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/kitchen_source.dart';
import 'package:tabkha/features/discovery/location_source.dart';
import 'package:tabkha/features/discovery/screens/cook_profile_screen.dart';

const _umm = SeedData.verifiedCookId; // Umm Karim, cutoff 17:00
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
  _Harness(this.cart, this.stats, this.reviews);
  final CartController cart;
  final MockVendorStatsRepository stats;
  final MockReviewRepository reviews;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String vendorId = _umm,
  double? distanceKm = 1.2,
  LocationSource location = const NoLocationSource(),
  DateTime? now,
  KitchenSource? kitchens,
  DishRepository? dishRepo,
  ReviewRepository? reviewRepo,
  void Function(MockVendorStatsRepository, MockReviewRepository)? seed,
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
  final stats = MockVendorStatsRepository();
  final reviews = MockReviewRepository();
  seed?.call(stats, reviews);

  final router = GoRouter(
    initialLocation: '/kitchen/$vendorId',
    routes: [
      GoRoute(
        path: AppPaths.cookProfile,
        name: AppRoutes.cookProfile,
        builder: (_, s) => CookProfileScreen(
          vendorId: s.pathParameters['vendorId']!,
          distanceKm: distanceKm,
          location: location,
          now: () => now ?? _noon,
        ),
      ),
      GoRoute(
        path: AppPaths.dishDetails,
        name: AppRoutes.dishDetails,
        builder: (_, s) =>
            Scaffold(body: Text('Dish ${s.pathParameters['dishId']}')),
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
        Provider<DishRepository>.value(value: dishRepo ?? MockDishRepository()),
        Provider<VendorStatsRepository>.value(value: stats),
        Provider<ReviewRepository>.value(value: reviewRepo ?? reviews),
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
  return _Harness(cart, stats, reviews);
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String key) async {
  await _scrollTo(tester, find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  group('CookProfileScreen', () {
    testWidgets(
      'loaded: header, hours, summary, menu with allergens, add to cart, reviews, about',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await _pump(tester);

        expect(find.text("Umm Karim's Kitchen"), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);
        expect(find.text('5 (1 review)'), findsOneWidget);
        expect(find.text('1.2 km away'), findsOneWidget);
        expect(find.text('Accepting orders'), findsOneWidget);
        expect(find.text('Home-style Egyptian meals.'), findsOneWidget);
        expect(find.text('Up to 15 orders a day'), findsOneWidget);
        expect(find.text('Order before 5:00 PM'), findsOneWidget);
        expect(
          find.text('Customers praise the taste and temperature.'),
          findsOneWidget,
        );
        expect(find.text('From 1 verified order'), findsOneWidget);

        // Today's menu: available dishes only (Basbousa is unavailable).
        await _scrollTo(tester, find.byKey(const ValueKey('menu-dish_3')));
        expect(find.byKey(const ValueKey('menu-dish_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('menu-dish_2')), findsOneWidget);
        expect(find.byKey(const ValueKey('menu-dish_4')), findsNothing);
        expect(
          find.byKey(const ValueKey('allergen-dish_3-gluten')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('Contains Gluten')),
          findsOneWidget,
        );
        expect(find.text('45 EGP'), findsOneWidget);

        // Add uses Islam's cart; the View cart bar appears.
        expect(find.byKey(const Key('profile-view-cart')), findsNothing);
        await tester.tap(find.byKey(const ValueKey('add-dish_3')));
        await tester.pumpAndSettle();
        expect(find.text('Koshari added to cart'), findsOneWidget);
        expect(h.cart.state.quantity, 1);
        expect(h.cart.state.vendor!.uid, _umm);
        expect(find.byKey(const Key('profile-view-cart')), findsOneWidget);
        expect(find.text('View cart'), findsOneWidget);

        // Reviews tab.
        await _openTab(tester, 'profile-tab-reviews');
        expect(find.byKey(const ValueKey('review-review_1')), findsOneWidget);
        expect(
          find.text('Customer'),
          findsOneWidget,
          reason: 'no customerName on the seed review',
        );
        expect(find.text('Delicious and arrived hot.'), findsOneWidget);

        // About tab.
        await _openTab(tester, 'profile-tab-about');
        expect(find.byKey(const Key('profile-about')), findsOneWidget);
        expect(find.text('Kitchen verified by Tabkha'), findsOneWidget);

        await tester.tap(find.byKey(const Key('profile-view-cart')));
        await tester.pumpAndSettle();
        expect(find.text('Cart destination'), findsOneWidget);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );

    testWidgets('menu updates after an empty snapshot without reopening', (
      tester,
    ) async {
      final dishes = MockDishRepository();
      final originalMenu = await dishes.watchByVendor(_umm).first;
      for (final dish in originalMenu) {
        await dishes.update(dish.copyWith(isAvailable: false));
      }

      await _pump(tester, dishRepo: dishes);
      expect(find.text('Menu (0)'), findsOneWidget);
      expect(find.byKey(const Key('profile-menu-empty')), findsOneWidget);

      // Like Firestore's server response arriving after its cached snapshot.
      final cabbage = originalMenu.firstWhere((d) => d.id == 'dish_1');
      await dishes.update(cabbage.copyWith(isAvailable: true));
      await tester.pumpAndSettle();
      expect(find.text('Menu (1)'), findsOneWidget);
      expect(find.byKey(const Key('profile-menu-empty')), findsNothing);
      await _scrollTo(tester, find.byKey(const ValueKey('menu-dish_1')));
      expect(find.text('Stuffed Cabbage'), findsOneWidget);

      await dishes.update(cabbage.copyWith(isAvailable: false));
      await tester.pumpAndSettle();
      expect(find.text('Menu (0)'), findsOneWidget);
      expect(find.byKey(const ValueKey('menu-dish_1')), findsNothing);
      expect(find.byKey(const Key('profile-menu-empty')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping a dish opens dishDetails', (tester) async {
      await _pump(tester);
      await _scrollTo(tester, find.byKey(const ValueKey('menu-dish_1')));
      await tester.tap(find.text('Stuffed Cabbage'));
      await tester.pumpAndSettle();
      expect(find.text('Dish dish_1'), findsOneWidget);
    });

    for (final (label, id) in [
      ('pending', SeedData.pendingCookId),
      ('rejected', SeedData.rejectedCookId),
      ('suspended', SeedData.suspendedCookId),
      ('missing', 'no_such_cook'),
    ]) {
      testWidgets('$label kitchen shows "kitchen unavailable"', (tester) async {
        await _pump(tester, vendorId: id);
        expect(find.byKey(const Key('profile-unavailable')), findsOneWidget);
        expect(find.text('Kitchen unavailable'), findsOneWidget);
        expect(find.byKey(const Key('profile-error')), findsNothing);
        await tester.tap(find.text('Browse cooks'));
        await tester.pumpAndSettle();
        expect(find.text('Home destination'), findsOneWidget);
      });
    }

    testWidgets('null review summary shows a neutral card, not an error', (
      tester,
    ) async {
      await _pump(
        tester,
        seed: (stats, _) => stats.upsert(
          const VendorStats(vendorId: _umm, ratingAvg: 4.5, ratingCount: 3),
        ),
      );
      expect(find.byKey(const Key('profile-no-summary')), findsOneWidget);
      expect(find.text('No summary yet'), findsOneWidget);
      expect(find.byKey(const Key('profile-summary')), findsNothing);
      expect(find.byKey(const Key('profile-error')), findsNothing);
      expect(find.text('4.5 (3 reviews)'), findsOneWidget);
    });

    testWidgets('after the cutoff: closed for today and add buttons disabled', (
      tester,
    ) async {
      final h = await _pump(tester, now: DateTime(2026, 12, 5, 17, 0));
      expect(find.text('Closed for today'), findsOneWidget);
      expect(find.text('Closed for today, order tomorrow'), findsWidgets);
      await _scrollTo(tester, find.byKey(const ValueKey('add-dish_1')));
      expect(find.byKey(const Key('profile-closed-banner')), findsOneWidget);
      final add = tester.widget<IconButton>(
        find.byKey(const ValueKey('add-dish_1')),
      );
      expect(add.onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('add-dish_1')));
      await tester.pumpAndSettle();
      expect(h.cart.state.isEmpty, isTrue);
    });

    testWidgets('reviews: newest first, with names when stored', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        seed: (_, reviews) => reviews.create(
          Review(
            id: 'review_new',
            orderId: 'order_9',
            customerId: SeedData.customer2Id,
            vendorId: _umm,
            rating: 4,
            comment: 'Great koshari.',
            createdAt: DateTime(2026, 12, 3),
            customerName: 'Omar',
          ),
        ),
      );
      await _openTab(tester, 'profile-tab-reviews');
      expect(find.text('Omar'), findsOneWidget);
      final newer = tester
          .getTopLeft(find.byKey(const ValueKey('review-review_new')))
          .dy;
      final older = tester
          .getTopLeft(find.byKey(const ValueKey('review-review_1')))
          .dy;
      expect(newer, lessThan(older));
      expect(find.bySemanticsLabel(RegExp('Rated 4 out of 5')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a kitchen with no reviews shows the reviews empty state', (
      tester,
    ) async {
      await _pump(tester, reviewRepo: _NoReviews());
      await _openTab(tester, 'profile-tab-reviews');
      expect(find.byKey(const Key('profile-reviews-empty')), findsOneWidget);
      expect(find.text('No reviews yet'), findsOneWidget);
    });

    testWidgets('load error shows retry, which recovers', (tester) async {
      final kitchens = _FailingKitchens();
      await _pump(tester, kitchens: kitchens);
      expect(find.byKey(const Key('profile-error')), findsOneWidget);
      kitchens.fail = false;
      await tester.tap(find.byKey(const Key('profile-retry')));
      await tester.pumpAndSettle();
      expect(find.text("Umm Karim's Kitchen"), findsOneWidget);
    });

    testWidgets('opened without a distance: computed from GPS', (tester) async {
      await _pump(
        tester,
        distanceKm: null,
        location: const FixedLocationSource(GeoPoint2(29.96, 31.257)),
      );
      expect(find.text('0.1 km away'), findsOneWidget);
    });

    testWidgets('opened without a distance and GPS denied: no distance shown', (
      tester,
    ) async {
      await _pump(tester, distanceKm: null);
      expect(find.textContaining('km away'), findsNothing);
      expect(find.text("Umm Karim's Kitchen"), findsOneWidget);
    });

    for (final (language, scale) in [
      ('en', 1.0),
      ('en', 1.3),
      ('ar', 1.0),
      ('ar', 1.3),
    ]) {
      testWidgets(
        'tab labels stay on one line at 360px ($language, ${scale}x)',
        (tester) async {
          await _pump(tester, language: language, scale: scale, width: 360);
          expect(tester.takeException(), isNull);
          for (final key in [
            'profile-tab-menu',
            'profile-tab-reviews',
            'profile-tab-about',
          ]) {
            final tab = find.byKey(Key(key));
            await tester.ensureVisible(tab);
            await tester.pumpAndSettle();
            final texts = tester
                .renderObjectList<RenderParagraph>(
                  find.descendant(of: tab, matching: find.byType(RichText)),
                )
                .toList();
            expect(texts, isNotEmpty, reason: key);
            final lineHeight = texts.first.getMaxIntrinsicHeight(
              double.infinity,
            );
            for (final p in texts) {
              final label = p.text.toPlainText();
              expect(
                p.size.width,
                greaterThanOrEqualTo(
                  p.getMaxIntrinsicWidth(double.infinity) - 0.5,
                ),
                reason: '"$label" is squeezed or wrapped',
              );
              expect(
                p.size.height,
                lessThanOrEqualTo(
                  p.getMaxIntrinsicHeight(double.infinity) + 0.5,
                ),
                reason: '"$label" wraps to more than one line',
              );
            }
            // Everything in the tab (label, count) sits on the same line.
            final tops = texts
                .map((p) => p.localToGlobal(Offset.zero).dy)
                .toList();
            for (final top in tops) {
              expect(
                (top - tops.first).abs(),
                lessThan(lineHeight / 2),
                reason: '$key pieces are on different lines',
              );
            }
          }
          expect(
            find.text(language == 'en' ? 'Menu (3)' : 'القائمة (3)'),
            findsOneWidget,
          );
          expect(
            find.text(language == 'en' ? 'Reviews (1)' : 'التقييمات (1)'),
            findsOneWidget,
          );
        },
      );
    }

    testWidgets('Arabic, RTL and large text lay out without overflow', (
      tester,
    ) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(find.text('ملف الطباخ'), findsOneWidget);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('profile-list'))),
        ),
        TextDirection.rtl,
      );
      await _scrollTo(tester, find.byKey(const ValueKey('menu-dish_3')));
      await _openTab(tester, 'profile-tab-reviews');
      await _openTab(tester, 'profile-tab-about');
      expect(tester.takeException(), isNull);
    });
  });
}

/// A reviews repository with nothing in it.
class _NoReviews implements ReviewRepository {
  @override
  Future<Review?> get(String id) async => null;
  @override
  Stream<List<Review>> watchForVendor(String vendorId) =>
      Stream.value(const []);
  @override
  Future<List<Review>> listForVendor(String vendorId) async => const [];
  @override
  Future<bool> existsForOrder(String orderId) async => false;
  @override
  Future<void> create(Review review) async {}
}
