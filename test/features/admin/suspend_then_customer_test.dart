import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';

import '../../support/fixed_geolocator.dart';
import '../../support/test_app.dart';

const _umm = SeedData.verifiedCookId;
final _ummTile = find.byKey(const ValueKey('home-cook-$_umm'));

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _logOutViaProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profile-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('profile-settings')));
  await tester.pumpAndSettle();
  await _tapVisible(tester, find.byKey(const Key('settings-logout')));
  await tester.tap(find.byKey(const Key('logout-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'MOCK app: admin suspends Umm Karim, then Sara in Maadi no longer sees her',
    (tester) async {
      useFixedGps(kMaadi.lat, kMaadi.lng);
      final app = await pumpTabkha(tester);

      // Before: Sara sees Umm Karim on Home.
      await loginAs(tester, 'sara@tabkha.test');
      await tester.scrollUntilVisible(
        _ummTile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_ummTile, findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await _logOutViaProfile(tester);

      // Admin suspends her from Vendors.
      await loginAs(tester, 'admin@tabkha.test');
      await tester.tap(find.byKey(const Key('admin-nav-vendors')));
      await tester.pumpAndSettle();
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('admin-vendor-toggle-$_umm')),
      );
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('admin-suspend-$_umm')),
      );
      await tester.tap(find.byKey(const Key('admin-confirm')));
      await tester.pumpAndSettle();
      expect(find.text("Umm Karim's Kitchen suspended"), findsOneWidget);

      // The mock trigger hid her kitchen and every dish, as the real one does.
      final v = (await app.vendors.get(_umm))!;
      expect(v.verificationStatus, VerificationStatus.suspended);
      expect(v.isVerified, isFalse);
      for (final id in ['dish_1', 'dish_2', 'dish_3', 'dish_4']) {
        expect((await app.dishes.get(id))!.vendorVerified, isFalse, reason: id);
      }

      await _logOutViaProfile(tester);

      // Sara, still in Maadi, no longer sees her or her dishes.
      await loginAs(tester, 'sara@tabkha.test');
      expect(find.text('Hello Sara'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('home-empty')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_ummTile, findsNothing);
      expect(find.text('No verified cooks nearby'), findsOneWidget);
      expect(
        find.byKey(const Key('home-for-you-empty')),
        findsOneWidget,
        reason:
            "her Stuffed Cabbage was Sara's recommendation; it is hidden now",
      );

      // Her profile is unavailable too.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('Hello Sara'))).go('/kitchen/$_umm');
      await tester.pumpAndSettle();
      expect(find.text('Kitchen unavailable'), findsOneWidget);
    },
  );
}
