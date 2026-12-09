import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tabkha/core/router/app_routes.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/features/orders/screens/cook_dashboard_screen.dart';
import 'package:tabkha/features/premium/screens/premium_plan_screen.dart';
import 'package:tabkha/features/premium/screens/weekly_insight_screen.dart';

import '../../support/test_app.dart';

Future<void> _showPlanAction(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('premium-toggle')),
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const Key('premium-plan-list')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(find.byKey(const Key('premium-toggle')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cook can enable Premium, read an insight, and return to Free', (
    tester,
  ) async {
    await pumpTabkha(tester);
    await loginAs(tester, 'cook@tabkha.test');
    final router = GoRouter.of(
      tester.element(find.byType(CookDashboardScreen)),
    );
    router.pushNamed(AppRoutes.weeklyInsight);
    await tester.pumpAndSettle();
    expect(
      find.text('Enable Premium to view your kitchen’s weekly insights.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('unlock-premium')));
    await tester.pumpAndSettle();
    await _showPlanAction(tester);
    await tester.tap(find.byKey(const Key('premium-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Premium is enabled'), findsOneWidget);
    expect(
      find.text('Free simulation. No payment or automatic renewal.'),
      findsOneWidget,
    );
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(WeeklyInsightScreen), findsOneWidget);
    expect(find.byKey(const Key('insight-spotlight')), findsOneWidget);
    router.pushNamed(AppRoutes.premiumPlan);
    await tester.pumpAndSettle();
    await _showPlanAction(tester);
    await tester.tap(find.byKey(const Key('premium-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Free plan'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(
      find.text('Enable Premium to view your kitchen’s weekly insights.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('insight-spotlight')), findsNothing);
  });

  testWidgets('Arabic plan screen supports large text at narrow width', (
    tester,
  ) async {
    final app = await pumpTabkha(
      tester,
      storedPrefs: {
        SettingsController.languageKey: 'ar',
        SettingsController.largeTextKey: true,
      },
    );
    tester.view.physicalSize = const Size(640, 1800);
    await app.controller.login('cook@tabkha.test', 'password123');
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(CookDashboardScreen)))
        .pushNamed(AppRoutes.premiumPlan);
    await tester.pumpAndSettle();
    expect(find.byType(PremiumPlanScreen), findsOneWidget);
    await _showPlanAction(tester);
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('premium-status'))),
      ),
      TextDirection.rtl,
    );
    await tester.tap(find.byKey(const Key('premium-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('بريميوم مفعّل'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
