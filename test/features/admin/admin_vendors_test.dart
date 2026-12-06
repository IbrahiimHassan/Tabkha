import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/core/vendor_stats/mock_vendor_stats_repository.dart';
import 'package:tabkha/core/vendor_stats/vendor_stats_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/core/vendors/vendor_repository.dart';
import 'package:tabkha/features/admin/screens/admin_vendors_screen.dart';
import 'package:tabkha/features/admin/verification_writer.dart';

import '../../support/recording_verification_writer.dart';

// Seed: verified Umm Karim's Kitchen (Maadi, rated 5 from 1 review),
// suspended Salwa's Kitchen (Zamalek), plus a pending and a rejected kitchen
// that belong to the Applications queue, not here.
const _umm = SeedData.verifiedCookId;
const _salwa = SeedData.suspendedCookId;

class _Harness {
  _Harness(this.vendors, this.writer);
  final MockVendorRepository vendors;
  final RecordingVerificationWriter writer;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String language = 'en',
  double scale = 1,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width * 2, 1800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final vendors = MockVendorRepository();
  final writer = RecordingVerificationWriter(vendors);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<VendorRepository>.value(value: vendors),
        Provider<VendorStatsRepository>.value(
          value: MockVendorStatsRepository(),
        ),
        Provider<VerificationWriter>.value(value: writer),
      ],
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
        home: const Scaffold(body: AdminVendorsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Harness(vendors, writer);
}

Finder _card(String uid) => find.byKey(ValueKey('admin-vendor-$uid'));

String _count(WidgetTester tester, String tab) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(Key('admin-vendors-tab-$tab')),
        matching: find.byType(Text),
      ),
    )
    .last
    .data!;

Future<void> _openTab(WidgetTester tester, String tab) async {
  await tester.ensureVisible(find.byKey(Key('admin-vendors-tab-$tab')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('admin-vendors-tab-$tab')));
  await tester.pumpAndSettle();
}

Future<void> _expand(WidgetTester tester, String uid) async {
  final toggle = find.byKey(ValueKey('admin-vendor-toggle-$uid'));
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('AdminVendorsScreen', () {
    testWidgets(
      'All / Verified / Suspended with counts; applications are not listed',
      (tester) async {
        await _pump(tester);
        expect(find.text('Vendors'), findsOneWidget);
        expect(find.text('1 active cook'), findsOneWidget);
        expect(_count(tester, 'all'), '2');
        expect(_count(tester, 'verified'), '1');
        expect(_count(tester, 'suspended'), '1');

        expect(_card(_umm), findsOneWidget);
        expect(_card(_salwa), findsOneWidget);
        expect(_card(SeedData.pendingCookId), findsNothing);
        expect(_card(SeedData.rejectedCookId), findsNothing);
        expect(find.text('5 (1 review)'), findsOneWidget);
        expect(find.text('New'), findsOneWidget, reason: 'Salwa has no stats');
        expect(find.text('Maadi, Cairo'), findsOneWidget);

        await _openTab(tester, 'verified');
        expect(_card(_umm), findsOneWidget);
        expect(_card(_salwa), findsNothing);
        await _openTab(tester, 'suspended');
        expect(_card(_salwa), findsOneWidget);
        expect(_card(_umm), findsNothing);
      },
    );

    testWidgets('search by kitchen name or area', (tester) async {
      await _pump(tester);
      await tester.enterText(
        find.byKey(const Key('admin-vendors-search')),
        'zamalek',
      );
      await tester.pumpAndSettle();
      expect(_card(_salwa), findsOneWidget);
      expect(_card(_umm), findsNothing);

      await tester.enterText(
        find.byKey(const Key('admin-vendors-search')),
        'UMM KARIM',
      );
      await tester.pumpAndSettle();
      expect(_card(_umm), findsOneWidget);
      expect(_card(_salwa), findsNothing);
      expect(_count(tester, 'all'), '2', reason: 'counts are not filtered');

      await tester.enterText(
        find.byKey(const Key('admin-vendors-search')),
        'pizza',
      );
      await tester.pumpAndSettle();
      expect(find.text('No vendors match “pizza”'), findsOneWidget);
    });

    testWidgets('a card expands to details and collapses again', (
      tester,
    ) async {
      await _pump(tester);
      await _expand(tester, _umm);
      expect(
        find.byKey(const ValueKey('admin-vendor-details-$_umm')),
        findsOneWidget,
      );
      expect(find.text('Cook ID: $_umm'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('5:00 PM'), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-suspend-$_umm')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-reinstate-$_umm')), findsNothing);
      await _expand(tester, _umm);
      expect(
        find.byKey(const ValueKey('admin-vendor-details-$_umm')),
        findsNothing,
      );
    });

    testWidgets(
      'suspend: confirmation, one status-only write, card moves to Suspended',
      (tester) async {
        final h = await _pump(tester);
        await _expand(tester, _umm);
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('admin-suspend-$_umm')),
        );
        expect(find.text("Suspend Umm Karim's Kitchen?"), findsOneWidget);
        await tester.tap(find.byKey(const Key('admin-confirm-cancel')));
        await tester.pumpAndSettle();
        expect(h.writer.calls, isEmpty, reason: 'cancel writes nothing');

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('admin-suspend-$_umm')),
        );
        await tester.tap(find.byKey(const Key('admin-confirm')));
        await tester.pumpAndSettle();

        expect(h.writer.calls, [('suspend', _umm, null)]);
        expect(find.text("Umm Karim's Kitchen suspended"), findsOneWidget);
        expect(_count(tester, 'verified'), '0');
        expect(_count(tester, 'suspended'), '2');
        expect(find.text('0 active cooks'), findsOneWidget);
        expect(
          (await h.vendors.get(_umm))!.verificationStatus,
          VerificationStatus.suspended,
        );
        expect(
          find.byKey(const ValueKey('admin-reinstate-$_umm')),
          findsOneWidget,
          reason: 'the open card now offers reinstate',
        );
      },
    );

    testWidgets('reinstate a suspended cook', (tester) async {
      final h = await _pump(tester);
      await _openTab(tester, 'suspended');
      await _expand(tester, _salwa);
      expect(find.byKey(const ValueKey('admin-suspend-$_salwa')), findsNothing);
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('admin-reinstate-$_salwa')),
      );
      expect(find.text("Reinstate Salwa's Kitchen?"), findsOneWidget);
      await tester.tap(find.byKey(const Key('admin-confirm')));
      await tester.pumpAndSettle();

      expect(h.writer.calls, [('reinstate', _salwa, null)]);
      expect(find.text("Salwa's Kitchen reinstated"), findsOneWidget);
      expect(_count(tester, 'suspended'), '0');
      expect(_count(tester, 'verified'), '2');
      expect(
        find.byKey(const Key('admin-vendors-empty-suspended')),
        findsOneWidget,
      );
      expect(
        (await h.vendors.get(_salwa))!.verificationStatus,
        VerificationStatus.verified,
      );
    });

    testWidgets('a failed write shows a message and changes nothing', (
      tester,
    ) async {
      final h = await _pump(tester);
      h.writer.fail = true;
      await _expand(tester, _umm);
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('admin-suspend-$_umm')),
      );
      await tester.tap(find.byKey(const Key('admin-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't save the decision. Please try again."),
        findsOneWidget,
      );
      expect(
        (await h.vendors.get(_umm))!.verificationStatus,
        VerificationStatus.verified,
      );
    });

    testWidgets(
      'Arabic, RTL, 1.3x text at 360px: lists and expanded card fit',
      (tester) async {
        await _pump(tester, language: 'ar', scale: 1.3, width: 360);
        expect(tester.takeException(), isNull);
        expect(find.text('المطابخ'), findsOneWidget);
        expect(
          Directionality.of(
            tester.element(find.byKey(const Key('admin-vendors-list'))),
          ),
          TextDirection.rtl,
        );
        await _expand(tester, _umm);
        expect(find.text('إيقاف المطبخ'), findsOneWidget);
        await _openTab(tester, 'suspended');
        await _expand(tester, _salwa);
        expect(find.text('إعادة تفعيل المطبخ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
