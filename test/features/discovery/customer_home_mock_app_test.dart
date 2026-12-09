import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:tabkha/core/seed_data.dart';

import '../../support/test_app.dart';

const _maadi = (lat: 29.96, lng: 31.257);

/// The Android emulator's default fix (Googleplex), ~12,000 km from Cairo.
const _emulatorDefault = (lat: 37.422, lng: -122.084);

Position _position(
  ({double lat, double lng}) p, {
  Duration age = Duration.zero,
}) => Position(
  latitude: p.lat,
  longitude: p.lng,
  timestamp: DateTime.now().subtract(age),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

/// Behaves like an emulator whose location was set to Maadi in Extended
/// Controls: that location is injected as a GPS fix, so only a high-accuracy
/// request gets it. A balanced-power request (no Wi-Fi or cell location on the
/// emulator) never gets a fix and times out. The fused provider's last known
/// location is still the emulator's old default.
class _EmulatorGeolocator extends GeolocatorPlatform {
  _EmulatorGeolocator({this.gpsFix, this.lastKnown});
  Position? gpsFix;
  Position? lastKnown;
  final requested = <LocationAccuracy>[];

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    final accuracy = locationSettings?.accuracy ?? LocationAccuracy.best;
    requested.add(accuracy);
    final usesGps = accuracy.index >= LocationAccuracy.high.index;
    if (!usesGps || gpsFix == null) {
      throw TimeoutException('no fix', locationSettings?.timeLimit);
    }
    return gpsFix!;
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => lastKnown;
}

Future<_EmulatorGeolocator> _useGeolocator(_EmulatorGeolocator fake) async {
  final original = GeolocatorPlatform.instance;
  GeolocatorPlatform.instance = fake;
  addTearDown(() => GeolocatorPlatform.instance = original);
  return fake;
}

final _ummKarim = find.byKey(
  const ValueKey('home-cook-${SeedData.verifiedCookId}'),
);

Future<void> _openHome(WidgetTester tester) async {
  await pumpTabkha(tester);
  await loginAs(tester, 'sara@tabkha.test');
  expect(find.text('Hello Sara'), findsOneWidget);
}

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('MOCK app on an emulator', () {
    testWidgets(
      'location set to Maadi: Umm Karim is listed, also after relocating and widening',
      (tester) async {
        final gps = await _useGeolocator(
          _EmulatorGeolocator(
            gpsFix: _position(_maadi),
            lastKnown: _position(
              _emulatorDefault,
              age: const Duration(days: 3),
            ),
          ),
        );
        await _openHome(tester);

        expect(find.text('Current location'), findsOneWidget);
        await _scrollTo(tester, _ummKarim);
        expect(_ummKarim, findsOneWidget);
        expect(find.byKey(const Key('home-empty')), findsNothing);

        // Tap the location pill: GPS is read again and she is still there.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
        await tester.pumpAndSettle();
        final before = gps.requested.length;
        await tester.tap(find.byKey(const Key('home-location')));
        await tester.pumpAndSettle();
        expect(gps.requested.length, before + 1);
        await _scrollTo(tester, _ummKarim);
        expect(_ummKarim, findsOneWidget);

        // Widening re-queries and keeps her.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('home-chip-distance')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('home-chip-distance')));
        await tester.pumpAndSettle();
        // Drag the distance slider to its 50 km end.
        await tester.drag(
          find.byKey(const Key('filter-distance-slider')),
          const Offset(2000, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Within 50 km'), findsOneWidget);
        await tester.tap(find.byKey(const Key('home-filters-done')));
        await tester.pumpAndSettle();
        await _scrollTo(tester, _ummKarim);
        expect(_ummKarim, findsOneWidget);
      },
    );

    testWidgets(
      'no fresh fix and only a stale far-away last fix: falls back to Cairo',
      (tester) async {
        await _useGeolocator(
          _EmulatorGeolocator(
            lastKnown: _position(
              _emulatorDefault,
              age: const Duration(days: 3),
            ),
          ),
        );
        await _openHome(tester);
        expect(find.text('Cairo (default)'), findsOneWidget);
        await _scrollTo(tester, _ummKarim);
        expect(
          _ummKarim,
          findsOneWidget,
          reason: 'Maadi is ~9.6 km from the Cairo default',
        );
      },
    );

    testWidgets('no fresh fix but a recent last fix: uses it', (tester) async {
      await _useGeolocator(
        _EmulatorGeolocator(
          lastKnown: _position(_maadi, age: const Duration(minutes: 1)),
        ),
      );
      await _openHome(tester);
      expect(find.text('Current location'), findsOneWidget);
      await _scrollTo(tester, _ummKarim);
      expect(find.text('0.1 km'), findsOneWidget);
    });

    testWidgets(
      'tapping Umm Karim opens her Cook Profile with the distance from Home',
      (tester) async {
        await _useGeolocator(_EmulatorGeolocator(gpsFix: _position(_maadi)));
        await _openHome(tester);
        await _scrollTo(tester, _ummKarim);
        await tester.tap(_ummKarim);
        await tester.pumpAndSettle();
        expect(find.text('Cook Profile'), findsOneWidget);
        expect(find.text("Umm Karim's Kitchen"), findsOneWidget);
        expect(find.text('0.1 km away'), findsOneWidget);
        await _scrollTo(tester, find.byKey(const ValueKey('menu-dish_1')));
        expect(find.text('Stuffed Cabbage'), findsOneWidget);

        // Profile -> dish -> cook card returns to the same profile.
        await tester.tap(find.text('Stuffed Cabbage'));
        await tester.pumpAndSettle();
        expect(find.text('Dish details'), findsOneWidget);
        expect(find.text('محشي كرنب'), findsOneWidget);
        await _scrollTo(tester, find.byKey(const Key('dish-cook-card')));
        await tester.tap(find.byKey(const Key('dish-cook-card')));
        await tester.pumpAndSettle();
        expect(find.text('Cook Profile'), findsOneWidget);
        expect(find.text('Dish details'), findsNothing);
      },
    );
  });
}
