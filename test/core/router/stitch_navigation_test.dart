import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/features/dishes/screens/my_dishes_screen.dart';
import 'package:tabkha/features/earnings/screens/earnings_screen.dart';
import 'package:tabkha/features/orders/screens/incoming_orders_screen.dart';
import 'package:tabkha/features/orders/screens/order_history_screen.dart';
import 'package:tabkha/features/profile/screens/profile_screen.dart';
import 'package:tabkha/features/discovery/screens/customer_home_screen.dart';

import '../../support/test_app.dart';

Future<void> _select(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(ValueKey('stitch-nav-$name')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cook destinations consistently expose all four working tabs', (
    tester,
  ) async {
    await pumpTabkha(tester);
    await loginAs(tester, 'cook@tabkha.test');
    await _select(tester, AppRoutes.earnings);
    expect(find.byType(EarningsScreen), findsOneWidget);
    await _select(tester, AppRoutes.myDishes);
    expect(find.byType(MyDishesScreen), findsOneWidget);
    expect(
      find.byKey(ValueKey('stitch-nav-${AppRoutes.earnings}')),
      findsOneWidget,
    );
    await _select(tester, AppRoutes.profile);
    expect(find.byType(ProfileScreen), findsOneWidget);
    await _select(tester, AppRoutes.incomingOrders);
    expect(find.byType(IncomingOrdersScreen), findsOneWidget);
    await _select(tester, AppRoutes.earnings);
    expect(find.byType(EarningsScreen), findsOneWidget);
  });
  testWidgets(
    'customer Home Orders Profile navigation stays in the customer area',
    (tester) async {
      await pumpTabkha(tester);
      await loginAs(tester, 'sara@tabkha.test');
      await _select(tester, AppRoutes.orderHistory);
      expect(find.byType(OrderHistoryScreen), findsOneWidget);
      await _select(tester, AppRoutes.profile);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(
        find.byKey(ValueKey('stitch-nav-${AppRoutes.earnings}')),
        findsNothing,
      );
      await _select(tester, AppRoutes.customerHome);
      expect(find.byType(CustomerHomeScreen), findsOneWidget);
    },
  );
}
