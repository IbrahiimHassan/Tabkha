import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/core/promo_codes/promo_code_repository.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/utils/memory_store.dart';
import 'package:tabkha/features/admin/screens/admin_promo_codes_screen.dart';

// Seed WELCOME10 (10%, 1/100, active) plus the codes added in _pump:
// MAADI50 live, RAMADAN15 exhausted, OFF5 switched off.

/// An in-memory repository that starts empty (the mock is always seeded).
class _EmptyPromos implements PromoCodeRepository {
  final _s = MemoryStore<PromoCode>(const [], (p) => p.code);
  @override
  Future<PromoCode?> get(String code) async => _s.get(code.toUpperCase());
  @override
  Stream<List<PromoCode>> watchAll() => _s.watchAll();
  @override
  Future<void> create(PromoCode promo) async => _s.put(promo);
  @override
  Future<void> update(PromoCode promo) async => _s.put(promo);
}

Future<PromoCodeRepository> _pump(
  WidgetTester tester, {
  PromoCodeRepository? repo,
  String language = 'en',
  double scale = 1,
  double width = 390,
}) async {
  // Tall enough that every card is built (ListView builds lazily).
  tester.view.physicalSize = Size(width * 2, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final promos = repo ?? MockPromoCodeRepository();
  if (repo == null) {
    await promos.create(
      const PromoCode(
        code: 'MAADI50',
        percent: 50,
        maxUses: 200,
        usedCount: 120,
      ),
    );
    await promos.create(
      const PromoCode(
        code: 'RAMADAN15',
        percent: 15,
        maxUses: 250,
        usedCount: 250,
      ),
    );
    await promos.create(
      const PromoCode(
        code: 'OFF5',
        percent: 5,
        maxUses: 50,
        usedCount: 3,
        active: false,
      ),
    );
  }
  await tester.pumpWidget(
    Provider<PromoCodeRepository>.value(
      value: promos,
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const Scaffold(body: AdminPromoCodesScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return promos;
}

Finder _card(String code) => find.byKey(ValueKey('promo-$code'));

String _count(WidgetTester tester, String filter) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(Key('promo-filter-$filter')),
        matching: find.byType(Text),
      ),
    )
    .last
    .data!;

String _summary(WidgetTester tester, String which) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(Key('promo-summary-$which')),
        matching: find.byType(Text),
      ),
    )
    .map((t) => t.data)
    .join(' ');

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _fillSheet(
  WidgetTester tester, {
  String? code,
  String? percent,
  String? maxUses,
}) async {
  final fields = {
    'promo-field-code': code,
    'promo-field-percent': percent,
    'promo-field-max': maxUses,
  };
  for (final MapEntry(:key, :value) in fields.entries) {
    if (value != null) await tester.enterText(find.byKey(Key(key)), value);
  }
  await _tapVisible(tester, find.byKey(const Key('promo-submit')));
}

void main() {
  group('AdminPromoCodesScreen', () {
    testWidgets('summary cards, filters with counts, and search', (
      tester,
    ) async {
      await _pump(tester);
      expect(_summary(tester, 'live'), 'Live vouchers 2 / 4 total');
      expect(_summary(tester, 'redeemed'), 'Redeemed 374 orders');
      expect(_count(tester, 'all'), '4');
      expect(_count(tester, 'active'), '2');
      expect(_count(tester, 'inactive'), '2');
      for (final code in ['MAADI50', 'OFF5', 'RAMADAN15', 'WELCOME10']) {
        expect(_card(code), findsOneWidget, reason: code);
      }
      expect(find.text('10% off'), findsOneWidget);
      expect(find.text('Uses left: 99 of 100'), findsOneWidget);
      expect(find.text('60% redeemed'), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('promo-filter-active')));
      expect(_card('WELCOME10'), findsOneWidget);
      expect(_card('MAADI50'), findsOneWidget);
      expect(_card('RAMADAN15'), findsNothing);
      expect(_card('OFF5'), findsNothing);

      await _tapVisible(tester, find.byKey(const Key('promo-filter-inactive')));
      expect(_card('RAMADAN15'), findsOneWidget);
      expect(_card('OFF5'), findsOneWidget);
      expect(_card('WELCOME10'), findsNothing);

      await _tapVisible(tester, find.byKey(const Key('promo-filter-all')));
      await tester.enterText(find.byKey(const Key('promo-search')), 'ram');
      await tester.pumpAndSettle();
      expect(_card('RAMADAN15'), findsOneWidget);
      expect(_card('WELCOME10'), findsNothing);
      await tester.enterText(find.byKey(const Key('promo-search')), 'nope');
      await tester.pumpAndSettle();
      expect(find.text('No codes match “NOPE”'), findsOneWidget);
    });

    testWidgets('exhausted code: red pill, nothing left, toggle disabled', (
      tester,
    ) async {
      await _pump(tester);
      final card = _card('RAMADAN15');
      await tester.ensureVisible(card);
      expect(
        find.descendant(of: card, matching: find.text('Exhausted')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Uses left: 0 of 250')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('100% redeemed')),
        findsOneWidget,
      );
      final toggle = tester.widget<Switch>(
        find.byKey(const ValueKey('promo-toggle-RAMADAN15')),
      );
      expect(toggle.onChanged, isNull);
      expect(toggle.value, isFalse);
      expect(
        find.descendant(of: _card('OFF5'), matching: find.text('Inactive')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _card('WELCOME10'), matching: find.text('Active')),
        findsOneWidget,
      );
    });

    testWidgets('create: valid code is stored uppercase, active, never used', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await tester.tap(find.byKey(const Key('promo-create')));
      await tester.pumpAndSettle();
      expect(find.text('Create promo code'), findsOneWidget);
      await _fillSheet(tester, code: 'summer20', percent: '20', maxUses: '150');
      expect(find.byType(PromoCodeSheet), findsNothing);
      expect(find.text('SUMMER20 created'), findsOneWidget);
      final p = (await repo.get('SUMMER20'))!;
      expect((p.percent, p.maxUses, p.usedCount, p.active), (20, 150, 0, true));
      expect(_count(tester, 'all'), '5');
    });

    testWidgets('create: duplicate code and invalid values are shown inline', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await tester.tap(find.byKey(const Key('promo-create')));
      await tester.pumpAndSettle();

      await _fillSheet(tester, code: 'welcome10', percent: '50', maxUses: '5');
      expect(find.text('This code already exists'), findsOneWidget);
      expect(find.byType(PromoCodeSheet), findsOneWidget);
      expect(
        (await repo.get('WELCOME10'))!.percent,
        10,
        reason: 'not overwritten',
      );

      await _fillSheet(tester, code: 'NEW1', percent: '0', maxUses: '5');
      expect(find.text('Enter a whole number from 1 to 100'), findsOneWidget);
      await _fillSheet(tester, percent: '101');
      expect(find.text('Enter a whole number from 1 to 100'), findsOneWidget);
      await _fillSheet(tester, percent: '12.5');
      expect(find.text('Enter a whole number from 1 to 100'), findsOneWidget);

      await _fillSheet(tester, code: 'NE W', percent: '10', maxUses: '0');
      expect(
        find.text('Use 3–20 letters or digits, no spaces'),
        findsOneWidget,
      );
      expect(
        find.text('Enter a whole number from 1 to 100,000'),
        findsOneWidget,
      );
      expect(await repo.get('NEW1'), isNull);

      await tester.tap(find.byKey(const Key('promo-cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(PromoCodeSheet), findsNothing);
    });

    testWidgets(
      'edit: code is read-only; maxUses below usedCount is rejected; usedCount kept',
      (tester) async {
        final repo = await _pump(tester);
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('promo-edit-MAADI50')),
        );
        expect(find.text('Edit MAADI50'), findsWidgets);
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('promo-field-code')))
              .readOnly,
          isTrue,
        );
        expect(find.text('Used so far: 120'), findsOneWidget);

        await _fillSheet(tester, maxUses: '100');
        expect(
          find.text("Can't be less than the 120 uses so far"),
          findsOneWidget,
        );
        expect((await repo.get('MAADI50'))!.maxUses, 200);

        await _fillSheet(tester, percent: '40', maxUses: '300');
        expect(find.text('MAADI50 saved'), findsOneWidget);
        final p = (await repo.get('MAADI50'))!;
        expect(
          (p.percent, p.maxUses, p.usedCount, p.code),
          (40, 300, 120, 'MAADI50'),
        );
        expect(find.text('Uses left: 180 of 300'), findsOneWidget);
      },
    );

    testWidgets('toggle deactivates and reactivates a code', (tester) async {
      final repo = await _pump(tester);
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('promo-toggle-WELCOME10')),
      );
      expect(find.text('WELCOME10 deactivated'), findsOneWidget);
      expect((await repo.get('WELCOME10'))!.active, isFalse);
      expect(_count(tester, 'active'), '1');
      expect(_summary(tester, 'live'), 'Live vouchers 1 / 4 total');

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('promo-toggle-WELCOME10')),
      );
      expect(find.text('WELCOME10 activated'), findsOneWidget);
      final p = (await repo.get('WELCOME10'))!;
      expect((p.active, p.usedCount), (true, 1));
    });

    testWidgets('empty state opens the create sheet', (tester) async {
      await _pump(tester, repo: _EmptyPromos());
      expect(find.text('No promo codes yet'), findsOneWidget);
      await tester.tap(find.byKey(const Key('promo-empty-create')));
      await tester.pumpAndSettle();
      expect(find.byType(PromoCodeSheet), findsOneWidget);
      await _fillSheet(tester, code: 'FIRST', percent: '15', maxUses: '10');
      expect(find.text('FIRST created'), findsOneWidget);
      expect(_card('FIRST'), findsOneWidget);
    });

    testWidgets('Arabic, RTL, 1.3x text at 360px: list and sheet fit', (
      tester,
    ) async {
      await _pump(tester, language: 'ar', scale: 1.3, width: 360);
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('admin-promo-list'))),
        ),
        TextDirection.rtl,
      );
      await tester.scrollUntilVisible(
        find.text('مستنفد'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('مستنفد'), findsOneWidget);
      await tester.scrollUntilVisible(
        _card('WELCOME10'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('promo-edit-MAADI50')),
      );
      await _fillSheet(tester, maxUses: '1');
      expect(
        find.text('لا يمكن أن يقل عن 120 استخدامًا حتى الآن'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
