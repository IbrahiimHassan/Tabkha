import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/auth/session.dart';
import 'package:tabkha/services/fcm/notification_coordinator.dart';
import 'package:tabkha/services/fcm/push_notification_service.dart';

import '../support/tracking_test_orders.dart';

PushMessage notification({
  String eventId = 'e1',
  String recipient = 'cust_1',
  String type = 'order_status',
  String status = 'accepted',
  String id = 'track-order',
  String time = '2026-12-06T12:00:00Z',
}) => PushMessage(
  data: {
    'type': type,
    'eventId': eventId,
    'recipientId': recipient,
    'orderId': id,
    'status': status,
    'occurredAt': time,
  },
  title: 'Order update',
  body: 'The kitchen accepted your order.',
);

SessionState session(String uid) => SessionState.signedIn(
  SeedData.users.firstWhere((u) => u.uid == uid),
  vendor: SeedData.vendors.where((v) => v.uid == uid).firstOrNull,
);

class _DelayedOrders extends LocalOrderRepository {
  final result = Completer<Order?>();
  @override
  Future<Order?> get(String id) => result.future;
}

void main() {
  late LocalOrderRepository orders;
  late NotificationCoordinator coordinator;
  late List<NotificationTarget> destinations;
  late int unavailable;
  setUp(() async {
    orders = LocalOrderRepository();
    await orders.create(trackingOrder(status: OrderStatus.accepted));
    destinations = [];
    unavailable = 0;
    coordinator = NotificationCoordinator(
      orders: orders,
      navigate: destinations.add,
      unavailable: () => unavailable++,
    );
  });
  tearDown(() {
    coordinator.dispose();
    orders.dispose();
  });

  test('foreground notification creates a banner without navigation, once per event', () async {
    coordinator.setSession(session('cust_1'));
    await coordinator.receive(notification());
    expect(coordinator.banner, isNotNull);
    expect(destinations, isEmpty);
    coordinator.dismiss();
    await coordinator.receive(notification());
    expect(coordinator.banner, isNull);
  });

  test(
    'taps read the current order and navigate once, even for an old status',
    () async {
      coordinator.setSession(session('cust_1'));
      await coordinator.open(notification(status: 'placed'));
      await coordinator.open(notification(status: 'placed'));
      expect(destinations.single.kind, NotificationTargetKind.customerOrder);
      expect(destinations.single.orderId, 'track-order');
    },
  );

  test('cold-start tap waits through session restoration and login', () async {
    await coordinator.open(notification());
    coordinator.setSession(const SessionState.signedOut());
    expect(destinations, isEmpty);
    coordinator.setSession(session('cust_1'));
    await Future<void>.delayed(Duration.zero);
    expect(destinations.length, 1);
  });

  test('wrong-account login discards a queued tap permanently', () async {
    await coordinator.open(notification());
    coordinator.setSession(session('cust_2'));
    coordinator.setSession(session('cust_1'));
    await Future<void>.delayed(Duration.zero);
    expect(destinations, isEmpty);
  });

  test(
    'recipient match alone cannot grant ownership of a foreign order',
    () async {
      coordinator.setSession(session('cust_2'));
      await coordinator.receive(notification(recipient: 'cust_2'));
      await coordinator.open(notification(recipient: 'cust_2'));
      expect(coordinator.banner, isNull);
      expect(destinations, isEmpty);
      expect(unavailable, 1);
    },
  );

  test('missing order reports unavailable without opening a route', () async {
    coordinator.setSession(session('cust_1'));
    await coordinator.open(notification(id: 'missing'));
    expect(destinations, isEmpty);
    expect(unavailable, 1);
  });

  test('unverified kitchens and wrong roles cannot open cook orders', () async {
    for (final uid in ['cook_pending', 'cook_suspended', 'cust_1', 'admin_1']) {
      coordinator.setSession(session(uid));
      await coordinator.open(
        notification(type: 'order_created', recipient: uid),
      );
    }
    expect(destinations, isEmpty);
    coordinator.setSession(session('cook_verified'));
    await coordinator.open(
      notification(type: 'order_created', recipient: 'cook_verified'),
    );
    expect(destinations.single.kind, NotificationTargetKind.cookOrder);
  });

  test(
    'existing vendor_status messages resolve only for cook sessions',
    () async {
      const message = PushMessage(
        data: {'type': 'vendor_status', 'status': 'rejected'},
      );
      coordinator.setSession(session('cust_1'));
      await coordinator.open(message);
      expect(destinations, isEmpty);
      coordinator.setSession(session('cook_rejected'));
      await coordinator.open(message);
      expect(destinations.single.kind, NotificationTargetKind.vendorStatus);
    },
  );

  test(
    'delayed foreground status messages do not regress the banner',
    () async {
      coordinator.setSession(session('cust_1'));
      await coordinator.receive(notification());
      await coordinator.receive(
        notification(eventId: 'older', status: 'placed'),
      );
      expect(coordinator.banner!.eventId, 'e1');
      await coordinator.receive(
        notification(eventId: 'old-time', time: '2026-12-05T12:00:00Z'),
      );
      expect(coordinator.banner!.eventId, 'e1');
    },
  );

  test(
    'logout clears a banner and invalidates an order read in progress',
    () async {
      final delayed = _DelayedOrders();
      final c = NotificationCoordinator(
        orders: delayed,
        navigate: destinations.add,
        unavailable: () => unavailable++,
      );
      c.setSession(session('cust_1'));
      final pending = c.open(notification());
      c.setSession(const SessionState.signedOut());
      delayed.result.complete(trackingOrder(status: OrderStatus.accepted));
      await pending;
      expect(destinations, isEmpty);
      c.dispose();
      delayed.dispose();
      coordinator.setSession(session('cust_1'));
      await coordinator.receive(notification());
      coordinator.setSession(const SessionState.signedOut());
      expect(coordinator.banner, isNull);
    },
  );

  test('malformed types, paths, timestamps and statuses are ignored', () async {
    coordinator.setSession(session('cust_1'));
    for (final message in [
      notification(type: 'arbitrary_route'),
      notification(id: '../admin'),
      notification(time: 'invalid'),
      notification(status: 'unknown'),
      notification(eventId: ''),
      notification(recipient: ''),
    ]) {
      await coordinator.open(message);
      await coordinator.receive(message);
    }
    expect(destinations, isEmpty);
    expect(coordinator.banner, isNull);
  });
  test('suspending a cook clears their order banner immediately', () async {
    coordinator.setSession(session('cook_verified'));
    await coordinator.receive(
      notification(type: 'order_created', recipient: 'cook_verified'),
    );
    expect(coordinator.banner, isNotNull);
    final cook = session('cook_verified');
    coordinator.setSession(
      SessionState.signedIn(
        cook.user!,
        vendor: cook.vendor!.copyWith(
          isVerified: false,
          verificationStatus: VerificationStatus.suspended,
        ),
      ),
    );
    expect(coordinator.banner, isNull);
  });
}
