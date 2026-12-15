import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/features/discovery/home_filter.dart';
import 'package:tabkha/features/discovery/screens/nearby_map_screen.dart';
import 'package:tabkha/features/discovery/widgets/shared_widgets.dart';

import '../../support/test_app.dart';

/// Serves a 1x1 picture for every tile so no network is used.
class _FakeTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => MemoryImage(kTestPhoto);
}

Vendor _vendor(String uid, String name, double lat, double lng) => Vendor(
  uid: uid,
  kitchenName: name,
  bio: '',
  address: '',
  geo: GeoData(lat: lat, lng: lng, geohash: ''),
  verificationStatus: VerificationStatus.verified,
  isVerified: true,
  dailyCapacity: 8,
);

CookCard _card(Vendor v, {double km = 1.5, double? rating = 4.5}) =>
    CookCard(vendor: v, distanceKm: km, rating: rating, ratingCount: rating == null ? 0 : 12, dishes: const []);

final _umm = _vendor('umm', "Umm Karim's Kitchen", 29.96, 31.26);
final _beit = _vendor('beit', 'Beit Sitti', 30.06, 31.33);

Future<void> _pumpMap(WidgetTester tester, NearbyMapArgs args) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => NearbyMapScreen(args: args, tileProvider: _FakeTiles()),
      ),
      GoRoute(
        path: AppPaths.cookProfile,
        name: AppRoutes.cookProfile,
        builder: (_, s) => Scaffold(body: Text('Kitchen ${s.pathParameters['vendorId']}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('cook map', () {
    testWidgets('shows one pin per cook and no summary until one is tapped', (tester) async {
      await _pumpMap(
        tester,
        NearbyMapArgs(cooks: [_card(_umm), _card(_beit)], center: const GeoPoint2(30.0, 31.2)),
      );
      expect(find.byKey(const Key('nearby-map')), findsOneWidget);
      expect(find.byKey(const ValueKey('map-pin-umm')), findsOneWidget);
      expect(find.byKey(const ValueKey('map-pin-beit')), findsOneWidget);
      expect(find.byKey(const Key('map-summary')), findsNothing);
      expect(find.text('Cooks near you'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    });

    testWidgets('tapping a pin shows the kitchen, distance and rating', (tester) async {
      await _pumpMap(tester, NearbyMapArgs(cooks: [_card(_umm), _card(_beit, km: 8.2, rating: null)]));
      await tester.tap(find.byKey(const ValueKey('map-pin-umm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('map-summary')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('map-summary')), matching: find.text("Umm Karim's Kitchen")), findsOneWidget);
      expect(find.textContaining('1.5'), findsOneWidget);
      expect(find.textContaining('4.5'), findsOneWidget);

      // A cook with no ratings shows the distance only.
      await tester.tap(find.byKey(const ValueKey('map-pin-beit')));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byKey(const Key('map-summary')), matching: find.text('Beit Sitti')), findsOneWidget);
      expect(find.textContaining('8.2'), findsOneWidget);
      expect(find.textContaining('★'), findsNothing);
      expect(find.descendant(of: find.byKey(const Key('map-summary')), matching: find.text("Umm Karim's Kitchen")), findsNothing, reason: 'only the selected cook is summarised');
    });

    testWidgets('View kitchen opens that cook’s profile', (tester) async {
      await _pumpMap(tester, NearbyMapArgs(cooks: [_card(_umm)]));
      await tester.tap(find.byKey(const ValueKey('map-pin-umm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('map-open-kitchen')));
      await tester.pumpAndSettle();
      expect(find.text('Kitchen umm'), findsOneWidget);
    });

    testWidgets('with no cooks it says so instead of showing an empty map silently', (tester) async {
      await _pumpMap(tester, const NearbyMapArgs(cooks: []));
      expect(find.byKey(const Key('map-empty')), findsOneWidget);
      expect(find.text('No cooks to show on the map right now.'), findsOneWidget);
    });

    testWidgets('your own position is only drawn when it came from the GPS', (tester) async {
      await _pumpMap(tester, NearbyMapArgs(cooks: [_card(_umm)], center: const GeoPoint2(30.0, 31.2)));
      expect(find.byKey(const Key('map-you')), findsOneWidget);
      expect(find.byKey(const Key('map-default-note')), findsNothing);

      await _pumpMap(
        tester,
        NearbyMapArgs(cooks: [_card(_umm)], center: kCairoDefault, usingDefaultLocation: true),
      );
      expect(find.byKey(const Key('map-you')), findsNothing);
      expect(find.byKey(const Key('map-default-note')), findsOneWidget);
    });

    testWidgets('the screen works in Arabic', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => NearbyMapScreen(args: NearbyMapArgs(cooks: [_card(_umm)]), tileProvider: _FakeTiles())),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('الطهاة بالقرب منك'), findsOneWidget);
    });
  });

  group('live updates', () {
    testWidgets('cooks that load after the map opened appear as pins', (tester) async {
      final source = ValueNotifier<List<CookCard>>(const []);
      NearbyMapArgs read() => NearbyMapArgs(cooks: source.value);
      await _pumpMap(tester, NearbyMapArgs(cooks: const [], listenable: source, latest: read));
      expect(find.byKey(const Key('map-empty')), findsOneWidget);
      expect(find.byIcon(Icons.location_on), findsNothing);

      source.value = [_card(_umm), _card(_beit)];
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('map-empty')), findsNothing);
      expect(find.byKey(const ValueKey('map-pin-umm')), findsOneWidget);
      expect(find.byKey(const ValueKey('map-pin-beit')), findsOneWidget);
    });

    testWidgets('a refresh that removes a cook removes the pin and closes its card', (tester) async {
      final source = ValueNotifier<List<CookCard>>([_card(_umm), _card(_beit)]);
      NearbyMapArgs read() => NearbyMapArgs(cooks: source.value);
      await _pumpMap(tester, NearbyMapArgs(cooks: source.value, listenable: source, latest: read));
      await tester.tap(find.byKey(const ValueKey('map-pin-umm')));
      await tester.pump();
      expect(find.byKey(const Key('map-summary')), findsOneWidget);

      source.value = [_card(_beit)];
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('map-pin-umm')), findsNothing);
      expect(find.byKey(const ValueKey('map-pin-beit')), findsOneWidget);
      expect(find.byKey(const Key('map-summary')), findsNothing);
    });
  });

  group('cook markers', () {
    testWidgets('each cook is a photo and name label joined by a straight line to the spot', (tester) async {
      final withPhoto = Vendor(
        uid: 'om',
        kitchenName: 'Om Ahmed',
        bio: '',
        address: '',
        geo: const GeoData(lat: 29.99, lng: 31.43, geohash: ''),
        verificationStatus: VerificationStatus.verified,
        isVerified: true,
        dailyCapacity: 8,
        kitchenPhotoUrls: const ['assets/cart/rice_pudding.jpg'],
      );
      await _pumpMap(tester, NearbyMapArgs(cooks: [_card(withPhoto), _card(_umm)]));
      final marker = find.byKey(const ValueKey('map-pin-om'));
      expect(find.descendant(of: marker, matching: find.text('Om Ahmed')), findsOneWidget);
      final photo = tester.widget<PhotoThumb>(find.byKey(const Key('map-photo-om')));
      expect(photo.url, 'assets/cart/rice_pudding.jpg');
      expect(find.byKey(const Key('map-line-om')), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('map-line-om'))).width, 2);
      // No classic pin icon any more.
      expect(find.byIcon(Icons.location_on), findsNothing);
      // A cook with no photo still shows a placeholder in the label.
      expect(find.byKey(const Key('map-photo-umm')), findsOneWidget);
    });

    testWidgets('the line ends exactly on the bottom of the marker (the cook location)', (tester) async {
      await _pumpMap(tester, NearbyMapArgs(cooks: [_card(_umm)]));
      final box = tester.getRect(find.byKey(const ValueKey('map-pin-umm')));
      final line = tester.getRect(find.byKey(const Key('map-line-umm')));
      expect(line.center.dx, closeTo(box.center.dx, 0.5));
      expect(line.bottom, lessThan(box.bottom));
      expect(box.bottom - line.bottom, lessThan(20)); // only the end dot below it
    });
  });

  group('farther cooks', () {
    testWidgets('cooks beyond the near distance get grey pins and a legend', (tester) async {
      final far = _card(_beit, km: 18);
      await _pumpMap(
        tester,
        NearbyMapArgs(
          cooks: [_card(_umm, km: 2)],
          nearKm: 10,
          loadFarther: () async => [_card(_umm, km: 2), far],
        ),
      );
      await tester.pumpAndSettle();
      Color colorOf(String id) =>
          tester.widget<Container>(find.byKey(Key('map-line-$id'))).color!;
      expect(find.byKey(const ValueKey('map-pin-umm')), findsOneWidget);
      expect(find.byKey(const ValueKey('map-pin-beit')), findsOneWidget);
      expect(colorOf('umm'), isNot(Colors.grey));
      expect(colorOf('beit'), Colors.grey);
      expect(find.text('Grey pins are farther than 10 km'), findsOneWidget);
      // The far cook can still be opened.
      await tester.tap(find.byKey(const ValueKey('map-pin-beit')));
      await tester.pump();
      expect(find.byKey(const Key('map-summary')), findsOneWidget);
    });

    testWidgets('no near cooks but farther ones: pins show instead of the empty card', (tester) async {
      await _pumpMap(
        tester,
        NearbyMapArgs(cooks: const [], loadFarther: () async => [_card(_beit, km: 18)]),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('map-empty')), findsNothing);
      expect(find.byKey(const ValueKey('map-pin-beit')), findsOneWidget);
    });

    testWidgets('a failed farther lookup leaves the near pins alone', (tester) async {
      await _pumpMap(
        tester,
        NearbyMapArgs(cooks: [_card(_umm)], loadFarther: () async => throw StateError('offline')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('map-pin-umm')), findsOneWidget);
      expect(find.byKey(const Key('map-legend')), findsNothing);
    });
  });

  group('Home to map', () {
    testWidgets('a customer opens the map from Home and sees the nearby cooks', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      await tester.tap(find.byKey(const Key('home-map')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('nearby-map')), findsOneWidget);
      expect(find.text('Cooks near you'), findsWidgets);
    });
  });

  group('dish photos', () {
    testWidgets('a bundled assets/ path loads from the app', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PhotoThumb(url: 'assets/cart/rice_pudding.jpg', width: 50, height: 50),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<AssetImage>());
    });

    testWidgets('no photo shows the placeholder icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PhotoThumb(url: null, width: 50, height: 50, icon: Icons.restaurant),
        ),
      );
      expect(find.byIcon(Icons.restaurant), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });
}
