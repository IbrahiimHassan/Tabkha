import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/insights/insight_repository.dart';
import 'package:tabkha/core/insights/mock_insight_repository.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/subscriptions/subscription_repository.dart';
import 'package:tabkha/core/subscriptions/mock_subscription_repository.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/premium/screens/weekly_insight_screen.dart';

class _Insights extends MockInsightRepository {
  int watches = 0;
  bool fail = false;
  bool empty = false;
  @override
  Stream<List<Insight>> watchForVendor(String vendorId) {
    watches++;
    if (fail) throw StateError('offline');
    if (empty) return Stream.value([]);
    return super.watchForVendor(vendorId);
  }
}

Future<AuthController> _pump(
  WidgetTester tester,
  MockSubscriptionRepository plans,
  _Insights insights,
) async {
  final auth = AuthController(
    MockAuthRepository(seeded: true),
    MockUserRepository(),
    MockVendorRepository(),
  );
  await auth.login('cook@tabkha.test', 'password123');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider<SubscriptionRepository>.value(value: plans),
        Provider<InsightRepository>.value(value: insights),
      ],
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const WeeklyInsightScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
  });
  return auth;
}

Future<void> _plan(MockSubscriptionRepository plans, String plan) =>
    plans.upsert(
      Subscription(
        vendorId: SeedData.verifiedCookId,
        plan: plan,
        status: 'simulated',
      ),
    );

void main() {
  testWidgets(
    'insight reads start only with Premium and clear on downgrade/logout',
    (tester) async {
      final plans = MockSubscriptionRepository();
      final insights = _Insights();
      final auth = await _pump(tester, plans, insights);
      expect(insights.watches, 0);
      await _plan(plans, 'premium');
      await tester.pumpAndSettle();
      expect(insights.watches, 1);
      expect(find.text(SeedData.insights.first.text), findsOneWidget);
      expect(find.byKey(const Key('insight-spotlight')), findsOneWidget);
      await _plan(plans, 'free');
      await tester.pumpAndSettle();
      expect(find.text(SeedData.insights.first.text), findsNothing);
      await auth.logout();
      await tester.pumpAndSettle();
      expect(
        find.text('This page is available to verified cooks.'),
        findsOneWidget,
      );
      expect(insights.watches, 1);
    },
  );

  testWidgets(
    'failed insight reads retry and explain when the first report is due',
    (tester) async {
      final plans = MockSubscriptionRepository();
      await _plan(plans, 'premium');
      final insights = _Insights()..fail = true;
      await _pump(tester, plans, insights);
      expect(
        find.text('Could not load weekly insights. Please retry.'),
        findsOneWidget,
      );
      insights.fail = false;
      insights.empty = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('insights-empty')), findsOneWidget);
      expect(
        find.text('Updated every Monday at 09:00 · Cairo'),
        findsOneWidget,
      );
    },
  );
}
