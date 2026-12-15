import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tabkha/core/l10n/app_localizations.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/features/orders/order_contact.dart';
import 'package:tabkha/features/orders/widgets/cook_contact_card.dart';

import '../../support/tracking_test_orders.dart';

class _FailingSource implements OrderContactSource {
  int calls = 0;
  @override
  Future<CookContact> contactFor(String orderId) async {
    calls++;
    throw StateError('offline');
  }
}

Future<void> _pump(
  WidgetTester tester, {
  OrderContactSource? source,
  OrderStatus status = OrderStatus.accepted,
  UrlOpener? opener,
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [Provider<OrderContactSource?>.value(value: source)],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: CookContactCard(order: trackingOrder(status: status), opener: opener),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CookContact links', () {
    test('an Egyptian local number becomes an international WhatsApp link', () {
      expect(const CookContact(phone: '0100 555 1234').whatsappUri.toString(), 'https://wa.me/201005551234');
      expect(const CookContact(phone: '+20 100 555 1234').whatsappUri.toString(), 'https://wa.me/201005551234');
      expect(const CookContact(phone: '00201005551234').whatsappUri.toString(), 'https://wa.me/201005551234');
    });
    test('the call link keeps the plus and drops spaces and dashes', () {
      expect(const CookContact(phone: '+20 100-555 1234').callUri.toString(), 'tel:+201005551234');
      expect(const CookContact(phone: '0100 555 1234').callUri.toString(), 'tel:01005551234');
    });
    test('no digits means no phone', () {
      expect(const CookContact(phone: '').hasPhone, isFalse);
      expect(const CookContact(phone: ' - ').hasPhone, isFalse);
      expect(const CookContact(phone: '0100').hasPhone, isTrue);
    });
  });

  group('contactAvailable', () {
    test('only after the cook has accepted', () {
      expect(contactAvailable(OrderStatus.placed), isFalse);
      expect(contactAvailable(OrderStatus.rejected), isFalse);
      expect(contactAvailable(OrderStatus.cancelled), isFalse);
      for (final s in [
        OrderStatus.accepted, OrderStatus.preparing, OrderStatus.ready, OrderStatus.outForDelivery,
        OrderStatus.pickedUp, OrderStatus.delivered, OrderStatus.rated,
      ]) {
        expect(contactAvailable(s), isTrue, reason: s.name);
      }
    });
  });

  group('contact card', () {
    testWidgets('shows the cook phone with Call and WhatsApp buttons', (tester) async {
      final source = MockOrderContactSource(phone: '+20 100 555 1234');
      await _pump(tester, source: source);
      expect(find.text('Contact the cook'), findsOneWidget);
      expect(find.text('+20 100 555 1234'), findsOneWidget);
      expect(find.byKey(const Key('cook-contact-call')), findsOneWidget);
      expect(find.byKey(const Key('cook-contact-whatsapp')), findsOneWidget);
      expect(source.requested, ['track-order']);
    });

    testWidgets('Call and WhatsApp open the right links', (tester) async {
      final opened = <Uri>[];
      await _pump(tester, source: MockOrderContactSource(phone: '0100 555 1234'), opener: (u) async {
        opened.add(u);
        return true;
      });
      await tester.tap(find.byKey(const Key('cook-contact-call')));
      await tester.tap(find.byKey(const Key('cook-contact-whatsapp')));
      expect(opened.map((u) => u.toString()), ['tel:01005551234', 'https://wa.me/201005551234']);
    });

    testWidgets('says so when the link cannot be opened', (tester) async {
      await _pump(tester, source: MockOrderContactSource(), opener: (_) async => false);
      await tester.tap(find.byKey(const Key('cook-contact-call')));
      await tester.pump();
      expect(find.text('Could not open the app.'), findsOneWidget);
    });

    testWidgets('a cook without a phone number shows a message, no buttons', (tester) async {
      await _pump(tester, source: MockOrderContactSource(phone: ''));
      expect(find.byKey(const Key('cook-contact-none')), findsOneWidget);
      expect(find.byKey(const Key('cook-contact-call')), findsNothing);
    });

    testWidgets('a failed load offers a retry that asks again', (tester) async {
      final source = _FailingSource();
      await _pump(tester, source: source);
      expect(find.byKey(const Key('cook-contact-retry')), findsOneWidget);
      expect(find.byKey(const Key('cook-contact-phone')), findsNothing);
      await tester.tap(find.byKey(const Key('cook-contact-retry')));
      await tester.pumpAndSettle();
      expect(source.calls, 2);
    });

    testWidgets('renders nothing when the app provides no contact source', (tester) async {
      await _pump(tester, source: null);
      expect(find.byKey(const Key('cook-contact-card')), findsNothing);
    });

    testWidgets('Arabic labels, with the number kept left-to-right', (tester) async {
      await _pump(tester, source: MockOrderContactSource(), locale: const Locale('ar'));
      expect(find.text('تواصل مع الطباخ'), findsOneWidget);
      expect(find.text('اتصال'), findsOneWidget);
      expect(find.text('واتساب'), findsOneWidget);
    });
  });
}
