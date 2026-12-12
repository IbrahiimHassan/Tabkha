import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/settings/settings_controller.dart';
import 'package:tabkha/core/users/mock_user_repository.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/auth/auth_controller.dart';
import 'package:tabkha/features/auth/auth_repository.dart';
import 'package:tabkha/main.dart';
import 'package:tabkha/features/orders/screens/order_tracking_screen.dart';
import 'package:tabkha/features/orders/screens/cook_order_details_screen.dart';
import 'package:tabkha/services/fcm/push_notification_service.dart';

import '../support/tracking_test_orders.dart';

class _Push implements PushNotificationService {
  final messages = StreamController<PushMessage>.broadcast();
  final taps = StreamController<PushMessage>.broadcast();
  PushMessage? initial;
  @override
  Stream<PushMessage> get foreground => messages.stream;
  @override
  Stream<PushMessage> get opened => taps.stream;
  @override
  Future<PushMessage?> initialMessage() async => initial;
}

PushMessage _message({bool cook = false, bool ar = false}) => PushMessage(
  title: ar ? 'تحديث الطلب' : 'Order update',
  body: ar ? 'وافق المطبخ على طلبك.' : 'The kitchen accepted your order.',
  data: {
    'type': cook ? 'order_created' : 'order_status',
    'eventId': 'e1',
    'recipientId': cook ? 'cook_verified' : 'cust_1',
    'orderId': 'track-order',
    'status': 'accepted',
    'occurredAt': '2026-12-06T12:00:00Z',
  },
);

Future<({GoRouter router, AuthController auth, _Push push})> _pump(
  WidgetTester tester, {
  String? email = 'sara@tabkha.test',
  PushMessage? initial,
  bool ar = false,
  bool large = false,
  double width = 430,
}) async {
  tester.view.physicalSize = Size(width, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    SettingsController.languageKey: ar ? 'ar' : 'en',
    SettingsController.largeTextKey: large,
  });
  final settings = SettingsController(await SharedPreferences.getInstance());
  final accounts = MockAuthRepository(seeded: true);
  if (email != null) await accounts.signIn(email, 'password123');
  final vendors = MockVendorRepository();
  final auth = AuthController(accounts, MockUserRepository(), vendors);
  final orders = TrackingTestOrders();
  await orders.create(trackingOrder(status: OrderStatus.accepted));
  final push = _Push()..initial = initial;
  await tester.pumpWidget(
    TabkhaApp(
      auth: auth,
      settings: settings,
      vendors: vendors,
      orders: orders,
      notifications: push,
      useGoogleFonts: false,
    ),
  );
  await tester.pumpAndSettle();
  final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    settings.dispose();
    orders.dispose();
    await push.messages.close();
    await push.taps.close();
  });
  return (router: router, auth: auth, push: push);
}

void main() {
  testWidgets(
    'foreground toast can be swiped away and expires without navigation',
    (tester) async {
      final h = await _pump(tester);
      h.push.messages.add(_message());
      await tester.pumpAndSettle();
      await tester.fling(
        find.byKey(const Key('notification-banner')),
        const Offset(0, -240),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-banner')), findsNothing);
      final next = _message();
      h.push.messages.add(
        PushMessage(
          title: next.title,
          body: next.body,
          data: {...next.data, 'eventId': 'e2'},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-banner')), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-banner')), findsNothing);
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/home',
      );
    },
  );
  testWidgets(
    'foreground banner waits for View, opens tracking, and Back returns Home',
    (tester) async {
      final h = await _pump(tester);
      h.push.messages.add(_message());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-banner')), findsOneWidget);
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/home',
      );
      await tester.tap(find.byKey(const Key('notification-view')));
      await tester.pumpAndSettle();
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/orders/track-order',
      );
      expect(find.byKey(const Key('notification-banner')), findsNothing);
      expect(find.byType(OrderTrackingScreen), findsOneWidget);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/home',
      );
    },
  );
  testWidgets(
    'background tap and repeated delivery do not stack the same order',
    (tester) async {
      final h = await _pump(tester);
      h.push.taps.add(_message());
      await tester.pumpAndSettle();
      h.push.taps.add(_message());
      await tester.pumpAndSettle();
      h.router.pop();
      await tester.pumpAndSettle();
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/home',
      );
    },
  );
  testWidgets(
    'cold-start tap survives sign-in and opens the owning customer order',
    (tester) async {
      final h = await _pump(tester, email: null, initial: _message());
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/login',
      );
      await h.auth.login('sara@tabkha.test', 'password123');
      await tester.pumpAndSettle();
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/orders/track-order',
      );
    },
  );
  testWidgets(
    'cook notification opens details with dashboard as the back destination',
    (tester) async {
      final h = await _pump(
        tester,
        email: 'cook@tabkha.test',
        initial: _message(cook: true),
      );
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/cook/orders/track-order',
      );
      expect(find.byType(CookOrderDetailsScreen), findsOneWidget);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/cook/dashboard',
      );
    },
  );
  testWidgets(
    'Arabic large-text banner fits a narrow screen and can be dismissed',
    (tester) async {
      final h = await _pump(tester, ar: true, large: true, width: 320);
      h.push.messages.add(_message(ar: true));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-view')), findsOneWidget);
      expect(
        Directionality.of(
          tester.element(find.byKey(const Key('notification-banner'))),
        ),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('notification-dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-banner')), findsNothing);
    },
  );
  testWidgets(
    'logout clears the foreground banner and old-account taps are ignored',
    (tester) async {
      final h = await _pump(tester);
      h.push.messages.add(_message());
      await tester.pumpAndSettle();
      await h.auth.logout();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification-banner')), findsNothing);
      await h.auth.login('omar@tabkha.test', 'password123');
      await tester.pumpAndSettle();
      h.push.taps.add(_message());
      await tester.pumpAndSettle();
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/home',
      );
    },
  );
  testWidgets(
    'unavailable notification order shows a message and keeps Home open',
    (tester) async {
      final h = await _pump(tester);
      final message = _message();
      h.push.taps.add(
        PushMessage(data: {...message.data, 'orderId': 'missing'}),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This order was not found or is unavailable to your account.',
        ),
        findsOneWidget,
      );
      expect(
        h.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/home',
      );
    },
  );
}
