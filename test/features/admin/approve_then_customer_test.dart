import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';

import '../../support/fixed_geolocator.dart';
import '../../support/test_app.dart';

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
      useFixedGps(kNasrCity.lat, kNasrCity.lng);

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
