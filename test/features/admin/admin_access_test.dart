import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/admin/screens/admin_queue_screen.dart';
import 'package:tabkha/features/admin/screens/application_review_screen.dart';

import '../../support/test_app.dart';

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first));

Future<void> _go(WidgetTester tester, String path) async {
  _router(tester).go(path);
  await tester.pumpAndSettle();
}

void main() {
  group('admin routes are admin-only (Ibrahim\'s route guard)', () {
    for (final (email, landing) in [
      ('sara@tabkha.test', 'Hello Sara'),
      ('cook@tabkha.test', null),
    ]) {
      testWidgets('$email cannot open the queue or a review', (tester) async {
        await pumpTabkha(tester);
        await loginAs(tester, email);
        for (final path in [
          '/admin/queue',
          '/admin/queue/${SeedData.pendingCookId}',
          '/admin/vendors',
        ]) {
          await _go(tester, path);
          expect(find.byType(AdminQueueScreen), findsNothing, reason: path);
          expect(
            find.byType(ApplicationReviewScreen),
            findsNothing,
            reason: path,
          );
          expect(find.text('Tabkha Admin'), findsNothing, reason: path);
          if (landing != null) {
            expect(find.text(landing), findsOneWidget, reason: path);
          }
        }
      });
    }
  });

  testWidgets('MOCK app: admin@tabkha.test approves Hanan from the queue', (
    tester,
  ) async {
    final app = await pumpTabkha(tester);
    await loginAs(tester, 'admin@tabkha.test');
    expect(find.byType(AdminQueueScreen), findsOneWidget);
    expect(find.text('Hanan Homemade'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('admin-app-${SeedData.pendingCookId}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-approve')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('admin-confirm')));
    await tester.pumpAndSettle();

    expect(find.byType(AdminQueueScreen), findsOneWidget);
    expect(find.text('Hanan Homemade approved'), findsOneWidget);
    expect(find.text('No pending applications'), findsOneWidget);
    final v = (await app.vendors.get(SeedData.pendingCookId))!;
    expect(v.verificationStatus, VerificationStatus.verified);
    expect(
      v.isVerified,
      isTrue,
      reason: 'the mock repository mirrors the trigger',
    );

    // Admins reach their own profile from the Profile tab, not a top icon.
    expect(find.byKey(const Key('profile-button')), findsNothing);
    expect(find.byKey(const Key('admin-nav-profile')), findsOneWidget);
    await tester.tap(profileTab());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-name')), findsOneWidget);
    // The Profile tab has one title bar, not the admin bar on top of it.
    expect(find.byType(AppBar), findsOneWidget);
    // And the other tabs still work.
    await tester.tap(find.byKey(const Key('admin-nav-vendors')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-name')), findsNothing);
  });

  testWidgets('MOCK app: admin creates SUMMER20 and switches it off', (
    tester,
  ) async {
    await pumpTabkha(tester);
    await loginAs(tester, 'admin@tabkha.test');
    await tester.tap(find.byKey(const Key('admin-nav-promo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('promo-WELCOME10')), findsOneWidget);

    await tester.tap(find.byKey(const Key('promo-create')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('promo-field-code')),
      'summer20',
    );
    await tester.enterText(find.byKey(const Key('promo-field-percent')), '20');
    await tester.enterText(find.byKey(const Key('promo-field-max')), '150');
    await tester.ensureVisible(find.byKey(const Key('promo-submit')));
    await tester.tap(find.byKey(const Key('promo-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SUMMER20 created'), findsOneWidget);

    final toggle = find.byKey(const ValueKey('promo-toggle-SUMMER20'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('SUMMER20 deactivated'), findsOneWidget);
    expect(tester.widget<Switch>(toggle).value, isFalse);
  });
}
