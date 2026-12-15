import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';

import '../../support/test_app.dart';

Future<void> _openHome(WidgetTester tester, {bool seedCart = false}) async {
  await pumpTabkha(tester, seedCart: seedCart);
  await loginAs(tester, 'sara@tabkha.test');
}

Finder _inBar(Finder f) => find.descendant(of: find.byType(AppBar), matching: f);

void main() {
  group('Customer Home top bar', () {
    testWidgets('shows the cart and map; no profile, history, search or bell icons', (tester) async {
      await _openHome(tester);
      expect(_inBar(find.byKey(const Key('cart-button'))), findsOneWidget);
      expect(_inBar(find.byKey(const Key('home-map'))), findsOneWidget);
      // Profile is a bottom tab now, not a top-right icon.
      expect(find.byKey(const Key('profile-button')), findsNothing);
      expect(find.byIcon(Icons.person_outline).evaluate().where((e) => e.findAncestorWidgetOfExactType<AppBar>() != null), isEmpty);
      expect(profileTab(), findsOneWidget);
      expect(find.byKey(const Key('home-order-history')), findsNothing);
      expect(_inBar(find.byIcon(Icons.search)), findsNothing);
      expect(find.byIcon(Icons.notifications_none), findsNothing);
      expect(find.byKey(const Key('home-notifications')), findsNothing);
      // The cart is in the top bar only, not repeated in the page body.
      expect(find.byKey(const Key('cart-button')), findsOneWidget);
    });

    testWidgets('the location text and its refresh pill are gone', (tester) async {
      await _openHome(tester);
      expect(find.byKey(const Key('home-location')), findsNothing);
      expect(find.text('Cairo (default)'), findsNothing);
      expect(find.text('Current location'), findsNothing);
      // The search field in the page is still there.
      expect(find.byKey(const Key('home-search')), findsOneWidget);
    });

    testWidgets('an empty cart shows no circle', (tester) async {
      await _openHome(tester);
      final badge = tester.widget<Badge>(_inBar(find.byType(Badge)));
      expect(badge.isLabelVisible, isFalse);
    });

    testWidgets('the cart icon shows a red circle with the number of items', (tester) async {
      await _openHome(tester, seedCart: true);
      final badge = tester.widget<Badge>(_inBar(find.byType(Badge)));
      expect(badge.isLabelVisible, isTrue);
      expect(badge.backgroundColor, const Color(0xFFD32F2F));
      expect(badge.textColor, Colors.white);
      expect(_inBar(find.text('${demoCart.quantity}')), findsOneWidget);
    });

    testWidgets('tapping the cart opens it', (tester) async {
      await _openHome(tester);
      await tester.tap(find.byKey(const Key('cart-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cart-button')), findsNothing);
    });
  });

  group('no test cart', () {
    testWidgets('a new customer starts with an empty cart and no "load test cart" button', (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      expect(find.byKey(const Key('load-test-cart')), findsNothing);
      final context = tester.element(find.byType(Scaffold).first);
      expect(context.read<CartController>().state.isEmpty, isTrue);
    });
  });
}
