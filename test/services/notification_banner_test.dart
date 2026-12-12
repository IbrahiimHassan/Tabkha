import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/theme/app_theme.dart';
import 'package:tabkha/services/fcm/notification_banner.dart';
import 'package:tabkha/services/fcm/notification_coordinator.dart';
import 'package:tabkha/services/fcm/push_notification_service.dart';

import '../support/stitch_preview.dart';

final _now = DateTime.utc(2026, 12, 9, 12);

Future<void> _pump(
  WidgetTester tester, {
  bool ar = false,
  bool large = false,
  DateTime? occurredAt,
  VoidCallback? open,
  VoidCallback? dismiss,
}) async {
  tester.view.physicalSize = Size(large ? 320 : 430, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final message = PushMessage(
    title: ar ? 'يتم تحضير طلبك' : 'Your order is being prepared',
    body: ar
        ? 'بدأ المطبخ تحضير طلبك.'
        : 'The kitchen started cooking your order.',
    data: const {},
  );
  await tester.pumpWidget(
    StitchPreview(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(ar ? 'ar' : 'en'),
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
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: NotificationBanner(
                intent: NotificationIntent(
                  message: message,
                  eventId: 'test',
                  kind: NotificationTargetKind.customerOrder,
                  occurredAt: occurredAt ?? _now,
                ),
                now: _now,
                onOpen: open ?? () {},
                onDismiss: dismiss ?? () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadStitchPreviewFonts);
  testWidgets(
    'Stitch toast is compact, white, timestamped, and opens from its body',
    (tester) async {
      var opened = 0;
      var closed = 0;
      await _pump(tester, open: () => opened++, dismiss: () => closed++);
      expect(find.text('now'), findsOneWidget);
      expect(
        tester
            .widget<Material>(find.byKey(const Key('notification-banner')))
            .color,
        Colors.white,
      );
      expect(
        tester.getSize(find.byKey(const Key('notification-banner'))).height,
        lessThan(150),
      );
      await captureStitchPreview(tester, '09-notification-banner');
      await tester.tap(find.text('The kitchen started cooking your order.'));
      expect(opened, 1);
      await tester.tap(find.byKey(const Key('notification-dismiss')));
      expect(closed, 1);
      expect(opened, 1);
    },
  );
  testWidgets('older events show their actual date instead of now', (
    tester,
  ) async {
    await _pump(tester, occurredAt: _now.subtract(const Duration(days: 3)));
    expect(find.text('now'), findsNothing);
    expect(find.textContaining('Dec'), findsOneWidget);
  });
  testWidgets(
    'Arabic large text remains readable with accessible dismiss action',
    (tester) async {
      await _pump(tester, ar: true, large: true);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('notification-banner'))),
        ),
        TextDirection.rtl,
      );
      expect(
        tester
            .widget<Semantics>(
              find.byKey(const Key('notification-dismiss-label')),
            )
            .properties
            .label,
        'إغلاق',
      );
      expect(tester.takeException(), isNull);
      await captureStitchPreview(tester, '09-notification-banner-ar-large');
    },
  );
}
