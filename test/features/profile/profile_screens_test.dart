import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

Future<TestApp> _openProfile(WidgetTester tester, String email) async {
  final app = await pumpTabkha(tester);
  await loginAs(tester, email);
  await tester.tap(find.byKey(const Key('profile-button')));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _openEdit(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('profile-edit')));
  await tester.pumpAndSettle();
}

void main() {
  group('profile overview', () {
    testWidgets('shows name, email, phone and role', (tester) async {
      await _openProfile(tester, 'sara@tabkha.test');
      expect(find.text('Profile'), findsWidgets);
      expect(find.text('Sara Ali'), findsOneWidget);
      expect(find.text('sara@tabkha.test'), findsOneWidget);
      expect(find.text('+201000000003'), findsOneWidget);
      expect(find.text('Customer'), findsOneWidget);
      expect(find.text('SA'), findsOneWidget); // avatar initials
    });

    testWidgets('a verified cook sees My dishes', (tester) async {
      await _openProfile(tester, 'cook@tabkha.test');
      expect(find.text('Home cook'), findsOneWidget);
      expect(find.byKey(const Key('profile-my-dishes')), findsOneWidget);
    });

    testWidgets('a customer has no My dishes entry', (tester) async {
      await _openProfile(tester, 'sara@tabkha.test');
      expect(find.byKey(const Key('profile-my-dishes')), findsNothing);
    });

    testWidgets('links to settings', (tester) async {
      await _openProfile(tester, 'sara@tabkha.test');
      await tester.tap(find.byKey(const Key('profile-settings')));
      await tester.pumpAndSettle();
      expect(find.text('Large text mode'), findsOneWidget);
    });
  });

  group('edit profile', () {
    testWidgets('starts with the current values and a locked email', (tester) async {
      await _openProfile(tester, 'sara@tabkha.test');
      await _openEdit(tester);
      expect(find.widgetWithText(TextFormField, 'Sara Ali'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '+201000000003'), findsOneWidget);
      final email = tester.widget<TextField>(find.descendant(
        of: find.byKey(const Key('edit-email')),
        matching: find.byType(TextField),
      ));
      expect(email.readOnly, isTrue);
      expect(find.text('Email cannot be changed here'), findsOneWidget);
    });

    testWidgets('saving updates the stored profile and the overview', (tester) async {
      final app = await _openProfile(tester, 'sara@tabkha.test');
      await _openEdit(tester);
      await tester.enterText(find.byKey(const Key('edit-name')), 'Sara Hassan');
      await tester.enterText(find.byKey(const Key('edit-phone')), '+201111111111');
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();

      final saved = (await app.users.get('cust_1'))!;
      expect(saved.name, 'Sara Hassan');
      expect(saved.phone, '+201111111111');
      expect(find.text('Profile updated'), findsOneWidget);
      expect(find.byKey(const Key('edit-save')), findsNothing, reason: 'should be back on the overview');
      expect(find.byKey(const Key('profile-name')), findsOneWidget);
    });

    testWidgets('role and admin flag are not changed by saving', (tester) async {
      final app = await _openProfile(tester, 'sara@tabkha.test');
      await _openEdit(tester);
      await tester.enterText(find.byKey(const Key('edit-name')), 'Someone Else');
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      final saved = (await app.users.get('cust_1'))!;
      expect(saved.role.value, 'customer');
      expect(saved.isAdmin, isFalse);
    });

    testWidgets('invalid values are rejected and nothing is saved', (tester) async {
      final app = await _openProfile(tester, 'sara@tabkha.test');
      await _openEdit(tester);
      await tester.enterText(find.byKey(const Key('edit-name')), '   ');
      await tester.enterText(find.byKey(const Key('edit-phone')), 'abc');
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      expect((await app.users.get('cust_1'))!.name, 'Sara Ali');
    });

    testWidgets('changing the language to Arabic is saved and applied', (tester) async {
      final app = await _openProfile(tester, 'sara@tabkha.test');
      await _openEdit(tester);
      await tester.tap(find.byKey(const Key('lang-ar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect((await app.users.get('cust_1'))!.language, 'ar');
      expect(app.settings.languageCode, 'ar');
      expect(find.text('الملف الشخصي'), findsWidgets);
    });
  });
}
