import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/main.dart';

import 'fake_checkout_repository.dart';

/// Everything a widget test needs to drive the app against in-memory data.
class TestApp {
  TestApp({
    required this.auth,
    required this.users,
    required this.vendors,
    required this.controller,
    required this.settings,
    required this.prefs,
  });

  final MockAuthRepository auth;
  final MockUserRepository users;
  final MockVendorRepository vendors;
  final AuthController controller;
  final SettingsController settings;
  final SharedPreferences prefs;
}

/// Pumps the whole app (seeded mock backend, no network fonts) and waits for
/// the splash to finish.
Future<TestApp> pumpTabkha(
  WidgetTester tester, {
  MockAuthRepository? auth,
  Map<String, Object> storedPrefs = const {},
  bool seedCart = false,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(storedPrefs);
  final prefs = await SharedPreferences.getInstance();

  final authRepo = auth ?? MockAuthRepository(seeded: true);
  final users = MockUserRepository();
  final vendors = MockVendorRepository();
  final controller = AuthController(authRepo, users, vendors);
  addTearDown(controller.dispose);
  final settings = SettingsController(prefs);
  final orders = LocalOrderRepository();
  addTearDown(orders.dispose);

  await tester.pumpWidget(
    TabkhaApp(
      auth: controller,
      settings: settings,
      useGoogleFonts: false,
      initialCart: seedCart ? demoCart : null,
      orderCache: orders,
      checkoutRepository: FakeCheckoutRepository(orders),
    ),
  );
  await tester.pumpAndSettle();
  return TestApp(
    auth: authRepo,
    users: users,
    vendors: vendors,
    controller: controller,
    settings: settings,
    prefs: prefs,
  );
}

/// Logs in through the real login screen.
Future<void> loginAs(
  WidgetTester tester,
  String email, {
  String password = 'password123',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
}
