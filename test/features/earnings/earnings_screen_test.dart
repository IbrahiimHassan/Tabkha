import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/ledger/ledger_repository.dart';
import 'package:tabkha/core/models/ledger_entry.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/features/earnings/screens/earnings_screen.dart';

import '../../support/stitch_preview.dart';

class _Ledger implements LedgerRepository {
  _Ledger({this.empty = false, this.fail = false});
  bool fail;
  final bool empty;

  @override
  Stream<List<LedgerEntry>> watchForVendor(String vendorId) => fail
      ? Stream.error(StateError('offline'))
      : Stream.value(
          empty
              ? []
              : [
                  LedgerEntry(
                    orderId: 'delivered',
                    vendorId: vendorId,
                    gross: 100,
                    commission: 10,
                    net: 90,
                    createdAt: DateTime.now(), // always inside "this week"
                  ),
                ],
        );
}

Future<AuthController> _pump(
  WidgetTester tester,
  _Ledger ledger, {
  String language = 'en',
  bool large = false,
}) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthController(
    MockAuthRepository(seeded: true),
    MockUserRepository(),
    MockVendorRepository(),
  );
  await auth.login('cook@tabkha.test', 'password123');
  expect(auth.session.user!.uid, SeedData.verifiedCookId);
  await tester.pumpWidget(
    StitchPreview(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          Provider<LedgerRepository>.value(value: ledger),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ar')],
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
          home: const EarningsScreen(),
        ),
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

void main() {
  setUpAll(loadStitchPreviewFonts);
  testWidgets('shows ledger totals, entries and empty period state', (
    tester,
  ) async {
    await _pump(tester, _Ledger());
    await captureStitchPreview(tester, '38-earnings');
    expect(find.byKey(const Key('earnings-net-total')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('earnings-net-total'))).data,
      'You earned 90 EGP',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('ledger-entry-delivered')),
      200,
    );
    expect(find.text('Order #delivered'), findsOneWidget);
    expect(find.textContaining('100 EGP'), findsWidgets);
  });

  testWidgets(
    'failed ledger read retries; empty ledger has explanatory state',
    (tester) async {
      final ledger = _Ledger(fail: true, empty: true);
      await _pump(tester, ledger);
      expect(find.byKey(const Key('earnings-error')), findsOneWidget);
      ledger.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('earnings-empty')),
        200,
      );
      expect(find.byKey(const Key('earnings-empty')), findsOneWidget);
      expect(find.textContaining('0 EGP'), findsWidgets);
    },
  );

  for (final language in ['en', 'ar']) {
    testWidgets(
      '$language large text fits narrow screens and clears on logout',
      (tester) async {
        final auth = await _pump(
          tester,
          _Ledger(),
          language: language,
          large: true,
        );
        expect(tester.takeException(), isNull);
        await captureStitchPreview(tester, '38-earnings-$language-large');
        if (language == 'ar') {
          expect(
            Directionality.of(tester.element(find.byType(EarningsScreen))),
            TextDirection.rtl,
          );
        }
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('ledger-entry-delivered')),
          200,
        );
        expect(tester.takeException(), isNull);
        await auth.logout();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('earnings-net-total')), findsNothing);
        expect(
          find.byKey(const ValueKey('ledger-entry-delivered')),
          findsNothing,
        );
      },
    );
  }
}
