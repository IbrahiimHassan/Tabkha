import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';

import '../../support/test_app.dart';

/// Hanan Homemade (cook_pending) is in Nasr City.
const _nasrCity = (lat: 30.0626, lng: 31.3300);

/// GPS that always answers with Nasr City.
class _NasrCityGps extends GeolocatorPlatform {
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
  }) async => Position(
    latitude: _nasrCity.lat,
    longitude: _nasrCity.lng,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => null;
}

const _hanan = SeedData.pendingCookId;
final _hananTile = find.byKey(const ValueKey('home-cook-$_hanan'));

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> _logOutViaProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profile-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('profile-settings')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings-logout')));
  await tester.tap(find.byKey(const Key('settings-logout')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('logout-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'MOCK app: admin approves Hanan, then Sara in Nasr City sees her and her dish',
    (tester) async {
      final original = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = _NasrCityGps();
      addTearDown(() => GeolocatorPlatform.instance = original);

      final app = await pumpTabkha(tester);

      // Before: Hanan is pending and her dish is hidden from customers.
      final before = await app.dishes.get('dish_5');
      expect(before!.vendorVerified, isFalse);

      // Admin approves Hanan.
      await loginAs(tester, 'admin@tabkha.test');
      await tester.tap(find.byKey(const ValueKey('admin-app-$_hanan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-approve')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('admin-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Hanan Homemade approved'), findsOneWidget);

      // The mock mirrors onVendorStatusChange: vendor and every dish.
      final vendor = (await app.vendors.get(_hanan))!;
      expect(vendor.verificationStatus, VerificationStatus.verified);
      expect(vendor.isVerified, isTrue);
      expect((await app.dishes.get('dish_5'))!.vendorVerified, isTrue);

      await _logOutViaProfile(tester);
      expect(find.text('User Login'), findsOneWidget);

      // Sara, in Nasr City, now finds Hanan on Home...
      await loginAs(tester, 'sara@tabkha.test');
      expect(find.text('Hello Sara'), findsOneWidget);
      expect(find.text('Current location'), findsOneWidget);
      await _scrollTo(tester, _hananTile);
      expect(find.byKey(const Key('home-empty')), findsNothing);
      expect(find.text('Hanan Homemade'), findsOneWidget);

      // ...and her dish on her profile.
      await tester.tap(_hananTile);
      await tester.pumpAndSettle();
      expect(find.text('Cook Profile'), findsOneWidget);
      await _scrollTo(tester, find.byKey(const ValueKey('menu-dish_5')));
      expect(find.text('Feteer Meshaltet'), findsOneWidget);
    },
  );
}
