import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/insights/insight_repository.dart';
import 'package:tabkha/core/insights/mock_insight_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/subscriptions/mock_subscription_repository.dart';
import 'package:tabkha/core/subscriptions/subscription_repository.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/premium/screens/premium_plan_screen.dart';
import 'package:tabkha/features/premium/screens/weekly_insight_screen.dart';

import '../../support/stitch_preview.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  bool premium = false,
  String language = 'en',
  double width = 400,
  bool large = false,
}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthController(
    MockAuthRepository(seeded: true),
    MockUserRepository(),
    MockVendorRepository(),
  );
  await auth.login('cook@tabkha.test', 'password123');
  final plans = MockSubscriptionRepository();
  if (premium) {
    await plans.upsert(
      const Subscription(
        vendorId: SeedData.verifiedCookId,
        plan: 'premium',
        status: 'simulated',
      ),
    );
  }
  final insights = MockInsightRepository();
  await insights.create(
    Insight(
      vendorId: SeedData.verifiedCookId,
      weekOf: DateTime.utc(2026, 12, 9),
      text: 'Thursday brought the most completed orders. Stuffed zucchini was your best-selling dish. Review your portions around these busy days.',
      metrics: {
        'reportKind': 'instant',
        'generatedAt': '2026-12-09T12:00:00Z',
        'periodStart': '2026-12-02T22:00:00Z',
        'periodEnd': '2026-12-09T12:00:00Z',
        'completedOrders': 53,
        'unitsSold': 60,
        'grossSales': 5300,
        'bestSellingDish': 'Stuffed zucchini',
        'busiestDay': '2026-12-03',
        'dailyOrders': [
          for (var i = 0; i < 7; i++)
            {
              'date': DateTime.utc(
                2026,
                12,
                3 + i,
              ).toIso8601String().substring(0, 10),
              'orders': [14, 8, 5, 6, 4, 7, 9][i],
            },
        ],
        'topDishes': [
          {
            'dishId': 'zucchini',
            'name': 'Stuffed zucchini (Kousa Mahshi)',
            'quantity': 38,
          },
          {
            'dishId': 'pudding',
            'name': 'Rice pudding with mastic',
            'quantity': 14,
          },
          {'dishId': 'hawawshi', 'name': 'Baladi Beef Hawawshi', 'quantity': 8},
        ],
      },
    ),
  );
  await tester.pumpWidget(
    StitchPreview(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          Provider<SubscriptionRepository>.value(value: plans),
          Provider<InsightRepository>.value(value: insights),
          Provider<VendorStatsRepository>(
            create: (_) => MockVendorStatsRepository(),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(useGoogleFonts: false),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(large ? 1.5 : 1)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
  });
}

void main() {
  setUpAll(loadStitchPreviewFonts);
  testWidgets('Premium matches hero, benefits and simulated price structure', (
    tester,
  ) async {
    await _pump(tester, const PremiumPlanScreen());
    expect(
      find.text('Grow your home kitchen with Tabkha Premium'),
      findsOneWidget,
    );
    expect(find.text('Included Privileges'), findsOneWidget);
    await captureStitchPreview(tester, '40-premium-plan');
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
    expect(find.text('SIMULATION'), findsOneWidget);
    await captureStitchPreview(tester, '40-premium-price');
    await tester.tap(find.byKey(const Key('premium-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Premium is enabled'), findsOneWidget);
    await captureStitchPreview(tester, '40-premium-active');
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'weekly insight displays real chart and dish distribution structure',
    (tester) async {
      await _pump(tester, const WeeklyInsightScreen(), premium: true);
      expect(find.text('Orders by Day'), findsOneWidget);
      expect(find.text('Top Dishes'), findsOneWidget);
      expect(find.text('38 · 63%'), findsOneWidget);
      await captureStitchPreview(tester, '41-weekly-insight');
      await tester.scrollUntilVisible(
        find.text('Customer Sentiment Pulse'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('weekly-insight-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await captureStitchPreview(tester, '41-weekly-insight-bottom');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('weekly insight remains usable in narrow Arabic large text', (
    tester,
  ) async {
    await _pump(
      tester,
      const WeeklyInsightScreen(),
      premium: true,
      language: 'ar',
      width: 320,
      large: true,
    );
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('insight-spotlight'))),
      ),
      TextDirection.rtl,
    );
    await captureStitchPreview(tester, '41-weekly-insight-ar-large');
    await tester.drag(
      find.byKey(const Key('weekly-insight-list')),
      const Offset(0, -650),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Free plan sees the designed Premium unlock card', (
    tester,
  ) async {
    await _pump(tester, const WeeklyInsightScreen());
    expect(find.byKey(const Key('unlock-premium')), findsOneWidget);
    expect(find.byKey(const Key('insight-spotlight')), findsNothing);
    await captureStitchPreview(tester, '41-insight-locked');
  });
}
