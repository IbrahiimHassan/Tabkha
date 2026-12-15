import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/discovery/screens/customer_home_screen.dart';
import 'package:tabkha/main.dart';

import '../../support/test_app.dart' show profileTab;

Future<void> _pumpApp(WidgetTester tester, {MockAuthRepository? auth}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final controller = AuthController(
    auth ?? MockAuthRepository(seeded: true),
    MockUserRepository(),
    MockVendorRepository(),
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(TabkhaApp(auth: controller, useGoogleFonts: false));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, int fieldIndex, String text) async {
  await tester.enterText(find.byType(TextFormField).at(fieldIndex), text);
}

void main() {
  group('login screen', () {
    testWidgets('signed-out users land on the login screen', (tester) async {
      await _pumpApp(tester);
      expect(find.text('User Login'), findsOneWidget);
      expect(find.text('Create a new account'), findsOneWidget);
    });

    testWidgets('empty form shows required-field errors', (tester) async {
      await _pumpApp(tester);
      await tester.tap(find.text('Log in'));
      await tester.pump();
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('wrong password shows an error banner and stays on login', (tester) async {
      await _pumpApp(tester);
      await _enter(tester, 0, 'sara@tabkha.test');
      await _enter(tester, 1, 'wrong-password');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect email or password'), findsOneWidget);
      expect(find.text('User Login'), findsOneWidget);
    });

    testWidgets('customer logs in and reaches home, then logs out', (tester) async {
      await _pumpApp(tester);
      await _enter(tester, 0, 'sara@tabkha.test');
      await _enter(tester, 1, 'password123');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
      expect(find.text('Hello Sara'), findsOneWidget);

      // Customer Home (AL-4) has no logout button: Profile > Settings > Log out.
      await tester.tap(profileTab());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-logout')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('User Login'), findsOneWidget);
    });

    testWidgets('a session persisted before launch skips the login screen', (tester) async {
      final auth = MockAuthRepository(seeded: true);
      await auth.signIn('sara@tabkha.test', 'password123');
      await _pumpApp(tester, auth: auth);
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
      expect(find.text('User Login'), findsNothing);
    });

    testWidgets('pending cook is routed to the under-review screen', (tester) async {
      await _pumpApp(tester);
      await _enter(tester, 0, 'pending@tabkha.test');
      await _enter(tester, 1, 'password123');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Your application is under review'), findsOneWidget);
    });

    testWidgets('admin is routed to the application queue', (tester) async {
      await _pumpApp(tester);
      await _enter(tester, 0, 'admin@tabkha.test');
      await _enter(tester, 1, 'password123');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      // AL-2: heading and bottom-nav label both read "Applications".
      expect(find.text('Applications'), findsWidgets);
    });
  });

  group('keyboard and placeholders', () {
    testWidgets('the password box shows a "Password" placeholder when empty', (tester) async {
      await _pumpApp(tester);
      expect(find.text('Password'), findsWidgets);
      final field = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(field.decoration!.hintText, 'Password');
    });

    testWidgets('tapping outside a text box closes the keyboard', (tester) async {
      await _pumpApp(tester);
      await tester.tap(find.byType(TextFormField).at(0));
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.context, isNotNull);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tapAt(const Offset(5, 300));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
    });
  });

  group('forgot password screen', () {
    testWidgets('sends a reset link and shows the confirmation', (tester) async {
      final auth = MockAuthRepository(seeded: true);
      await _pumpApp(tester, auth: auth);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Forgot Password'), findsOneWidget);

      await _enter(tester, 0, 'sara@tabkha.test');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();
      expect(find.text('Link sent. Check your inbox.'), findsOneWidget);
      expect(auth.resetRequests, ['sara@tabkha.test']);
    });

    testWidgets('unknown email shows a red "no account" error and sends nothing', (tester) async {
      final auth = MockAuthRepository(seeded: true);
      await _pumpApp(tester, auth: auth);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await _enter(tester, 0, 'nobody@tabkha.test');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();
      expect(find.text('There is no account with this email.'), findsOneWidget);
      expect(find.text('Link sent. Check your inbox.'), findsNothing);
      expect(auth.resetRequests, isEmpty);
      // Typing again and using a real account clears the error.
      await _enter(tester, 0, 'sara@tabkha.test');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();
      expect(find.text('There is no account with this email.'), findsNothing);
      expect(find.text('Link sent. Check your inbox.'), findsOneWidget);
    });

    testWidgets('invalid email is rejected before sending', (tester) async {
      await _pumpApp(tester);
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await _enter(tester, 0, 'nope');
      await tester.tap(find.text('Send reset link'));
      await tester.pump();
      expect(find.text('Enter a valid email address'), findsOneWidget);
    });
  });

  group('register screen', () {
    Future<void> openRegister(WidgetTester tester) async {
      await _pumpApp(tester);
      await tester.tap(find.text('Create a new account'));
      await tester.pumpAndSettle();
    }

    Future<void> fillValid(WidgetTester tester, {String email = 'fresh@tabkha.test'}) async {
      await _enter(tester, 0, 'Fresh User');
      await _enter(tester, 1, email);
      await _enter(tester, 2, '101 234 5678');
      await _enter(tester, 3, 'secret123');
      await _enter(tester, 4, 'secret123');
    }

    testWidgets('shows both role cards with the customer role preselected', (tester) async {
      await openRegister(tester);
      expect(find.text('Order food'), findsOneWidget);
      expect(find.text('Sell my cooking'), findsOneWidget);
      expect(find.text('This choice cannot be changed later.'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('empty form shows field errors and the terms error', (tester) async {
      await openRegister(tester);
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pump();
      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your phone number'), findsOneWidget);
      expect(find.text('Please accept the terms to continue'), findsOneWidget);
    });

    testWidgets('mismatched confirm password is rejected', (tester) async {
      await openRegister(tester);
      await fillValid(tester);
      await _enter(tester, 4, 'different123');
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pump();
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('terms must be accepted even when the rest is valid', (tester) async {
      await openRegister(tester);
      await fillValid(tester);
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pump();
      expect(find.text('Please accept the terms to continue'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('customer registers and lands on home', (tester) async {
      await openRegister(tester);
      await fillValid(tester);
      await tester.ensureVisible(find.byKey(const Key('terms-checkbox')));
      await tester.tap(find.byKey(const Key('terms-checkbox')));
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
      expect(find.text('Hello Fresh'), findsOneWidget);
    });

    testWidgets('cook registers and is sent to kitchen onboarding', (tester) async {
      await openRegister(tester);
      await tester.tap(find.byKey(const Key('role-cook')));
      await tester.pump();
      await fillValid(tester, email: 'newcook@tabkha.test');
      await tester.ensureVisible(find.byKey(const Key('terms-checkbox')));
      await tester.tap(find.byKey(const Key('terms-checkbox')));
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Your kitchen'), findsOneWidget);
    });

    testWidgets('an email that already exists shows an error', (tester) async {
      await openRegister(tester);
      await fillValid(tester, email: 'sara@tabkha.test');
      await tester.ensureVisible(find.byKey(const Key('terms-checkbox')));
      await tester.tap(find.byKey(const Key('terms-checkbox')));
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('An account with this email already exists'), findsOneWidget);
    });
  });
}
