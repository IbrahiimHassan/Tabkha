import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';

import '../../support/test_app.dart';

void main() {
  group('under review (pending cook)', () {
    testWidgets('shows the review status and progress steps', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'pending@tabkha.test');
      expect(find.text('Your application is under review'), findsOneWidget);
      expect(find.text("Hanan Homemade"), findsOneWidget);
      expect(find.text('Submitted'), findsOneWidget);
      expect(find.text('Under review'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
    });

    testWidgets('offers no edit or resubmit action', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'pending@tabkha.test');
      expect(find.byKey(const Key('edit-resubmit')), findsNothing);
    });

    testWidgets('moves to the dashboard live when the admin approves the kitchen', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'pending@tabkha.test');
      await app.vendors.setVerification('cook_pending', VerificationStatus.verified);
      await tester.pumpAndSettle();
      expect(find.text('Cook dashboard'), findsOneWidget);
    });
  });

  group('rejected cook', () {
    testWidgets("shows the admin's reason", (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'rejected@tabkha.test');
      expect(find.text('Your application was rejected'), findsOneWidget);
      expect(find.text('Reason from the admin'), findsOneWidget);
      expect(
        find.text('The ID photo is blurry. Please upload a clear photo of your ID.'),
        findsOneWidget,
      );
    });

    testWidgets('can edit and resubmit: opens the kitchen setup', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'rejected@tabkha.test');
      await tester.tap(find.byKey(const Key('edit-resubmit')));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3'), findsOneWidget);
    });

    testWidgets('falls back to a message when no reason was written', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'rejected@tabkha.test');
      final v = (await app.vendors.get('cook_rejected'))!;
      await app.vendors.update(Vendor(
        uid: v.uid,
        kitchenName: v.kitchenName,
        bio: v.bio,
        address: v.address,
        geo: v.geo,
        verificationStatus: VerificationStatus.rejected,
      ));
      await tester.pumpAndSettle();
      expect(find.text('No reason was provided.'), findsOneWidget);
    });

    testWidgets('returns to the review screen once resubmitted (status back to pending)', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'rejected@tabkha.test');
      await app.vendors.setVerification('cook_rejected', VerificationStatus.pending);
      await tester.pumpAndSettle();
      expect(find.text('Your application is under review'), findsOneWidget);
    });
  });

  group('suspended cook', () {
    testWidgets('is read-only: explanation only, no edit action', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'suspended@tabkha.test');
      expect(find.text('Your kitchen is suspended'), findsOneWidget);
      expect(find.text('Read-only'), findsOneWidget);
      expect(find.byKey(const Key('edit-resubmit')), findsNothing);
      expect(find.textContaining('Contact Tabkha support'), findsOneWidget);
    });

    testWidgets('cannot reach the onboarding or dashboard screens', (tester) async {
      final app = await pumpTabkha(tester);
      await loginAs(tester, 'suspended@tabkha.test');
      // Reinstating moves the cook to the dashboard; until then the guard holds.
      expect(find.text('Cook dashboard'), findsNothing);
      await app.vendors.setVerification('cook_suspended', VerificationStatus.verified);
      await tester.pumpAndSettle();
      expect(find.text('Cook dashboard'), findsOneWidget);
    });
  });

  group('shared actions on every status screen', () {
    for (final entry in {
      'pending@tabkha.test': 'Your application is under review',
      'rejected@tabkha.test': 'Your application was rejected',
      'suspended@tabkha.test': 'Your kitchen is suspended',
    }.entries) {
      testWidgets('${entry.value}: can open settings and log out', (tester) async {
        await pumpTabkha(tester);
        await loginAs(tester, entry.key);
        await tester.tap(find.byKey(const Key('status-settings')));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('status-logout')));
        await tester.pumpAndSettle();
        expect(find.text('User Login'), findsOneWidget);
      });
    }
  });
}
