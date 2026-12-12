import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/discovery/home_filter.dart';

Vendor _vendor(
  String uid,
  double lat,
  double lng, {
  bool verified = true,
  VerificationStatus? status,
  String? name,
}) => Vendor(
  uid: uid,
  kitchenName: name ?? 'Kitchen $uid',
  bio: '',
  address: '',
  geo: GeoData(lat: lat, lng: lng, geohash: ''),
  isVerified: verified,
  verificationStatus:
      status ??
      (verified ? VerificationStatus.verified : VerificationStatus.pending),
);

Dish _dish(
  String id,
  String vendorId, {
  double price = 50,
  List<String> tags = const [],
  List<String> allergens = const [],
  bool available = true,
  bool vendorVerified = true,
  String title = '',
  String titleAr = '',
}) => Dish(
  id: id,
  vendorId: vendorId,
  vendorVerified: vendorVerified,
  titleAr: titleAr.isEmpty ? id : titleAr,
  titleEn: title.isEmpty ? id : title,
  price: price,
  tags: tags,
  allergens: allergens,
  isAvailable: available,
);

VendorStats _stats(String vendorId, double avg, int count) =>
    VendorStats(vendorId: vendorId, ratingAvg: avg, ratingCount: count);

List<String> _ids(List<CookCard> cards) =>
    cards.map((c) => c.vendor.uid).toList();

void main() {
  group('haversineKm', () {
    test('is zero for the same point', () {
      expect(CookFeed.haversineKm(kCairoDefault, kCairoDefault), 0);
    });

    test('one degree of longitude on the equator is about 111 km', () {
      expect(
        CookFeed.haversineKm(const GeoPoint2(0, 0), const GeoPoint2(0, 1)),
        closeTo(111.19, 0.01),
      );
    });

    test('Tahrir to the seeded Maadi kitchen is about 9.6 km, both ways', () {
      const maadi = GeoPoint2(29.9602, 31.2569);
      final there = CookFeed.haversineKm(kCairoDefault, maadi);
      expect(there, closeTo(9.6, 0.2));
      expect(CookFeed.haversineKm(maadi, kCairoDefault), closeTo(there, 1e-9));
    });
  });

  group('nearby', () {
    test('keeps only verified cooks inside the radius, nearest first', () {
      final vendors = [
        _vendor('far', 30.0444, 31.40), // ~15.8 km east
        _vendor('near', 30.0444, 31.25), // ~1.4 km
        _vendor('mid', 30.0444, 31.30), // ~6.2 km
        _vendor('pending', 30.0444, 31.24, verified: false),
        // isVerified copied but status moved on: still hidden.
        _vendor(
          'suspended',
          30.0444,
          31.24,
          status: VerificationStatus.suspended,
        ),
      ];
      final out = CookFeed.nearby(vendors, kCairoDefault, 10);
      expect(out.map((c) => c.vendor.uid), ['near', 'mid']);
      expect(out.first.distanceKm, lessThan(out.last.distanceKm));
    });

    test('seed data: only the verified Maadi kitchen is near Cairo', () {
      final out = CookFeed.nearby(SeedData.vendors, kCairoDefault, 50);
      expect(out.map((c) => c.vendor.uid), [SeedData.verifiedCookId]);
    });

    test('a point exactly on the radius is included', () {
      final v = _vendor('edge', 0, 1);
      final d = CookFeed.haversineKm(
        const GeoPoint2(0, 0),
        const GeoPoint2(0, 1),
      );
      expect(CookFeed.nearby([v], const GeoPoint2(0, 0), d), hasLength(1));
    });
  });

  group('HomeFilters', () {
    test('defaults to 10 km with nothing else set', () {
      const f = HomeFilters();
      expect(f.maxDistanceKm, 10);
      expect(f.hasNarrowingFilters, isFalse);
      expect(f.filtersDishes, isFalse);
    });

    test('widening adds 5 km and stops at 50 km', () {
      var f = const HomeFilters(maxDistanceKm: 42);
      f = f.widened();
      expect(f.maxDistanceKm, 47);
      f = f.widened();
      expect(f.maxDistanceKm, 50);
      expect(f.canWiden, isFalse);
      expect(f.widened().maxDistanceKm, 50);
    });

    test(
      'starts from saved limits only: allergens, budget range, distance',
      () {
        final f = HomeFilters.fromPreferences(SeedData.preferences.first);
        expect(f.diet, isNull, reason: 'diet and "I prefer" tags never filter');
        expect(f.avoidAllergens, {'nuts'});
        expect(f.minPrice, isNull);
        expect(f.maxPrice, 120);
        expect(f.maxDistanceKm, 10);
        expect(HomeFilters.fromPreferences(null), const HomeFilters());
        final range = HomeFilters.fromPreferences(
          const Preferences(
            uid: 'u',
            preferredTags: ['spicy'],
            budgetMin: 40,
            budget: 150,
            maxDistance: 500,
          ),
        );
        expect((range.minPrice, range.maxPrice), (40, 150));
        expect(range.maxDistanceKm, 50, reason: 'capped');
        expect(range.diet, isNull);
      },
    );

    test('copyWith can clear a value, and toggleAllergen flips membership', () {
      final f = const HomeFilters(
        diet: 'vegan',
        maxPrice: 100,
      ).copyWith(diet: () => null);
      expect(f.diet, isNull);
      expect(f.maxPrice, 100);
      final a = f
          .toggleAllergen('nuts')
          .toggleAllergen('dairy')
          .toggleAllergen('nuts');
      expect(a.avoidAllergens, {'dairy'});
    });

    test('cleared keeps distance and search text only', () {
      const f = HomeFilters(
        diet: 'vegan',
        avoidAllergens: {'nuts'},
        maxPrice: 50,
        minRating: 4,
        maxDistanceKm: 20,
        query: 'koshari',
      );
      expect(
        f.cleared(),
        const HomeFilters(maxDistanceKm: 20, query: 'koshari'),
      );
    });

    test('equality ignores allergen order', () {
      expect(
        const HomeFilters(avoidAllergens: {'a', 'b'}),
        const HomeFilters(avoidAllergens: {'b', 'a'}),
      );
      expect(
        const HomeFilters(avoidAllergens: {'a', 'b'}).hashCode,
        const HomeFilters(avoidAllergens: {'b', 'a'}).hashCode,
      );
    });
  });

  group('apply', () {
    final a = NearbyCook(_vendor('a', 0, 0, name: 'Abla Fadila'), 1.2);
    final b = NearbyCook(_vendor('b', 0, 0, name: 'Beit Sitti'), 2.4);
    final c = NearbyCook(_vendor('c', 0, 0, name: 'Om Ahmed'), 8.0);
    final dishes = [
      _dish(
        'a1',
        'a',
        price: 40,
        tags: ['vegan'],
        allergens: ['Gluten'],
        title: 'Koshari',
      ),
      _dish(
        'a2',
        'a',
        price: 150,
        tags: ['traditional'],
        title: 'Molokhia',
        titleAr: 'ملوخية',
      ),
      _dish('b1', 'b', price: 90, tags: ['vegetarian'], allergens: ['nuts']),
      _dish('b2', 'b', price: 60, tags: ['healthy'], available: false),
      _dish('c1', 'c', price: 200, tags: ['spicy']),
    ];
    final stats = {'a': _stats('a', 4.8, 42), 'b': _stats('b', 4.2, 10)};

    List<CookCard> run(HomeFilters f, {List<NearbyCook>? cooks}) =>
        CookFeed.apply(
          cooks: cooks ?? [c, b, a],
          dishes: dishes,
          stats: stats,
          filters: f,
        );

    test('no filters: every cook within distance, nearest first', () {
      final out = run(const HomeFilters());
      expect(_ids(out), ['a', 'b', 'c']);
      expect(out.first.rating, 4.8);
      expect(out.first.ratingCount, 42);
      expect(out.last.rating, isNull, reason: 'c has no stats');
    });

    test('distance drops cooks beyond the limit', () {
      expect(_ids(run(const HomeFilters(maxDistanceKm: 5))), ['a', 'b']);
    });

    test('unavailable and unverified dishes are never listed', () {
      final out = run(const HomeFilters());
      expect(out[1].dishes.map((d) => d.id), ['b1']);
      final hidden = CookFeed.apply(
        cooks: [a],
        dishes: [_dish('x', 'a', vendorVerified: false)],
        stats: const {},
        filters: const HomeFilters(),
      );
      expect(hidden.single.dishes, isEmpty);
    });

    test(
      'rating keeps cooks at or above the minimum and drops unrated ones',
      () {
        expect(_ids(run(const HomeFilters(minRating: 4.5))), ['a']);
        expect(_ids(run(const HomeFilters(minRating: 4.2))), ['a', 'b']);
      },
    );

    test('diet matches tags, and vegan counts as vegetarian', () {
      expect(_ids(run(const HomeFilters(diet: 'vegetarian'))), ['a', 'b']);
      expect(_ids(run(const HomeFilters(diet: 'vegan'))), ['a']);
      expect(
        _ids(run(const HomeFilters(diet: 'healthy'))),
        isEmpty,
        reason: 'the only healthy dish is unavailable',
      );
    });

    test('excluded allergens hide those dishes, case-insensitively', () {
      final out = run(const HomeFilters(avoidAllergens: {'gluten', 'nuts'}));
      expect(_ids(out), ['a', 'c']);
      expect(out.first.dishes.map((d) => d.id), ['a2']);
    });

    test('price keeps cooks with at least one dish within budget', () {
      final out = run(const HomeFilters(maxPrice: 100));
      expect(_ids(out), ['a', 'b']);
      expect(out.first.dishes.map((d) => d.id), ['a1']);
    });

    test('filters combine', () {
      final out = run(
        const HomeFilters(
          diet: 'vegetarian',
          maxPrice: 100,
          avoidAllergens: {'nuts'},
        ),
      );
      expect(_ids(out), ['a']);
    });

    test('search matches kitchen names and dish titles in both languages', () {
      expect(_ids(run(const HomeFilters(query: 'beit'))), ['b']);
      expect(_ids(run(const HomeFilters(query: 'KOSHARI'))), ['a']);
      expect(_ids(run(const HomeFilters(query: 'ملوخية'))), ['a']);
      expect(_ids(run(const HomeFilters(query: 'spicy'))), ['c']);
      expect(_ids(run(const HomeFilters(query: 'pizza'))), isEmpty);
    });

    test('ties on distance sort by rating, then name', () {
      final x = NearbyCook(_vendor('x', 0, 0, name: 'Zed'), 3);
      final y = NearbyCook(_vendor('y', 0, 0, name: 'Yara'), 3);
      final z = NearbyCook(_vendor('z', 0, 0, name: 'Amal'), 3);
      final out = CookFeed.apply(
        cooks: [x, y, z],
        dishes: const [],
        stats: {'x': _stats('x', 4.9, 3)},
        filters: const HomeFilters(),
      );
      expect(_ids(out), ['x', 'z', 'y']);
    });

    test('an unverified cook is dropped even if the query returned it', () {
      final p = NearbyCook(_vendor('p', 0, 0, verified: false), 1);
      expect(_ids(run(const HomeFilters(), cooks: [p, a])), ['a']);
    });
  });

  group('topTags', () {
    test('most common tags first, ties alphabetical', () {
      final card = CookCard(
        vendor: _vendor('a', 0, 0),
        distanceKm: 1,
        rating: null,
        ratingCount: 0,
        dishes: [
          _dish('1', 'a', tags: ['Stews', 'healthy']),
          _dish('2', 'a', tags: ['stews', 'comfort']),
          _dish('3', 'a', tags: ['baked']),
        ],
      );
      expect(card.topTags(), ['stews', 'baked']);
    });
  });

  group('forYou', () {
    final dishes = [
      _dish('d1', 'a', allergens: ['nuts']),
      _dish('d2', 'b'),
      _dish('d3', 'a', available: false),
      _dish('d4', 'z'),
    ];
    Recommendation rec(List<String> ids) => Recommendation(
      uid: 'u',
      generatedAt: DateTime(2026, 12, 1),
      ranking: [
        for (final id in ids) RankedDish(dishId: id, reason: 'because $id'),
      ],
    );

    test('keeps the ranked order and attaches kitchen names it knows', () {
      final out = CookFeed.forYou(
        recommendation: rec(['d4', 'd2', 'd1']),
        dishes: dishes,
        kitchenNames: {'a': 'Kitchen A', 'b': 'Kitchen B'},
        filters: const HomeFilters(),
      );
      expect(out.map((i) => i.dish.id), ['d4', 'd2', 'd1']);
      expect(out.map((i) => i.kitchenName), [null, 'Kitchen B', 'Kitchen A']);
      expect(out[1].reason, 'because d2');
    });

    test('skips missing, unavailable, duplicate and allergen dishes', () {
      final out = CookFeed.forYou(
        recommendation: rec(['gone', 'd3', 'd1', 'd2', 'd2']),
        dishes: dishes,
        kitchenNames: const {},
        filters: const HomeFilters(avoidAllergens: {'nuts'}),
      );
      expect(out.map((i) => i.dish.id), ['d2']);
    });

    test('is empty when nothing is cached yet', () {
      expect(
        CookFeed.forYou(
          recommendation: null,
          dishes: dishes,
          kitchenNames: const {},
          filters: const HomeFilters(),
        ),
        isEmpty,
      );
    });
  });

  group('AL-5 search, sort and counts', () {
    final a = NearbyCook(_vendor('a', 0, 0, name: 'Abla Fadila'), 1.2);
    final b = NearbyCook(_vendor('b', 0, 0, name: 'Beit Sitti'), 2.4);
    final dishes = [
      _dish(
        'a1',
        'a',
        price: 40,
        tags: ['vegan'],
        title: 'Koshari',
        titleAr: 'كشري',
      ),
      _dish(
        'a2',
        'a',
        price: 150,
        tags: ['traditional'],
        allergens: ['nuts'],
        title: 'Basbousa',
      ),
      _dish('b1', 'b', price: 90, tags: ['healthy'], title: 'Lentil Soup'),
      _dish(
        'b2',
        'b',
        price: 60,
        tags: ['spicy'],
        available: false,
        title: 'Hawawshi',
      ),
    ];
    final stats = {'a': _stats('a', 4.5, 10), 'b': _stats('b', 4.9, 3)};

    List<String> search(
      HomeFilters f, {
      SearchSort sort = SearchSort.nearest,
      Set<String> taste = const {},
    }) => CookFeed.searchDishes(
      cooks: [b, a],
      dishes: dishes,
      stats: stats,
      filters: f,
      tasteTags: taste,
      sort: sort,
    ).map((r) => r.dish.id).toList();

    test('dish search: names in both languages, tags and kitchen name; unavailable never listed', () {
      expect(search(const HomeFilters()), ['a1', 'a2', 'b1']);
      expect(search(const HomeFilters(query: 'كشري')), ['a1']);
      expect(search(const HomeFilters(query: 'SOUP')), ['b1']);
      expect(search(const HomeFilters(query: 'healthy')), ['b1']);
      expect(search(const HomeFilters(query: 'beit')), ['b1']);
      expect(search(const HomeFilters(query: 'hawawshi')), isEmpty);
    });

    test('price range, allergens, rating and distance apply to dishes', () {
      expect(search(const HomeFilters(minPrice: 50, maxPrice: 100)), ['b1']);
      expect(search(const HomeFilters(avoidAllergens: {'nuts'})), ['a1', 'b1']);
      expect(search(const HomeFilters(minRating: 4.8)), ['b1']);
      expect(search(const HomeFilters(maxDistanceKm: 2)), ['a1', 'a2']);
    });

    test('sort: nearest, top rated (unrated last), lowest price', () {
      expect(search(const HomeFilters(), sort: SearchSort.rating), [
        'b1',
        'a1',
        'a2',
      ]);
      expect(search(const HomeFilters(), sort: SearchSort.price), [
        'a1',
        'b1',
        'a2',
      ]);
    });

    test(
      '"I prefer" tags only break ties and mark matches; they never filter',
      () {
        final results = CookFeed.searchDishes(
          cooks: [a, b],
          dishes: dishes,
          stats: stats,
          filters: const HomeFilters(),
          tasteTags: {'healthy'},
        );
        expect(results.map((r) => r.dish.id), [
          'a1',
          'a2',
          'b1',
        ], reason: 'distance still decides');
        expect(results.where((r) => r.matchesTaste).map((r) => r.dish.id), [
          'b1',
        ]);
        // Same distance: the taste match comes first.
        final tie = CookFeed.searchDishes(
          cooks: [a],
          dishes: [
            _dish('x', 'a', tags: ['spicy']),
            _dish('y', 'a', tags: ['healthy']),
          ],
          stats: stats,
          filters: const HomeFilters(),
          tasteTags: {'healthy'},
        );
        expect(tie.map((r) => r.dish.id), ['y', 'x']);
      },
    );

    test('cook sort by rating and by cheapest matching dish', () {
      final cards = CookFeed.apply(
        cooks: [a, b],
        dishes: dishes,
        stats: stats,
        filters: const HomeFilters(),
      );
      expect(
        CookFeed.sortCooks(cards, SearchSort.rating).map((c) => c.vendor.uid),
        ['b', 'a'],
      );
      expect(
        CookFeed.sortCooks(cards, SearchSort.price).map((c) => c.vendor.uid),
        ['a', 'b'],
      );
      expect(
        CookFeed.sortCooks(cards, SearchSort.nearest).map((c) => c.vendor.uid),
        ['a', 'b'],
      );
    });

    test('active count and reset', () {
      expect(const HomeFilters().activeCount, 0);
      const f = HomeFilters(
        diet: 'spicy',
        avoidAllergens: {'dairy', 'nuts'},
        minPrice: 40,
        maxPrice: 150,
        minRating: 4,
        maxDistanceKm: 5,
        query: 'stuffed',
      );
      expect(f.activeCount, 6);
      expect(f.reset(), const HomeFilters(query: 'stuffed'));
      expect(const HomeFilters(minPrice: 40).hasPriceRange, isTrue);
    });
  });
}
