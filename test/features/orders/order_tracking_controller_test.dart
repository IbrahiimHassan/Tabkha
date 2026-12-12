import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/orders/order_tracking_controller.dart';

import '../../support/tracking_test_orders.dart';

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late TrackingTestOrders orders;
  late OrderTrackingController controller;

  setUp(() {
    orders = TrackingTestOrders();
    controller = OrderTrackingController(
      repository: orders,
      orderId: 'track-order',
      customerId: SeedData.customer1Id,
    );
  });
  tearDown(() async {
    controller.dispose();
    orders.dispose();
    await orders.documentEvents?.close();
  });

  test(
    'subscribes to just the selected order and receives status changes live',
    () async {
      await orders.create(trackingOrder());
      controller.start();
      await _flush();
      expect(orders.watchedIds, ['track-order']);
      expect(controller.order!.status, OrderStatus.placed);
      expect(controller.canCancel, isTrue);
      await orders.create(trackingOrder(status: OrderStatus.preparing));
      await _flush();
      expect(controller.order!.status, OrderStatus.preparing);
      expect(controller.canCancel, isFalse);
      await orders.create(trackingOrder(status: OrderStatus.delivered));
      await _flush();
      expect(controller.order!.status, OrderStatus.delivered);
      expect(
        controller.order!.statusHistory.last.at,
        DateTime(2026, 12, 6, 12, 25),
      );
    },
  );

  test(
    'missing and foreign snapshots expose no order data or cancellation',
    () async {
      controller.start();
      await _flush();
      expect(controller.order, isNull);
      await orders.create(trackingOrder(customerId: SeedData.customer2Id));
      await _flush();
      expect(controller.order, isNull);
      expect(controller.canCancel, isFalse);
      expect(
        await controller.cancel(
          trackingOrder(customerId: SeedData.customer2Id),
        ),
        isFalse,
      );
      expect(orders.calls, isEmpty);
    },
  );

  test(
    'only cancellation of an owned placed order reaches the repository',
    () async {
      await orders.create(trackingOrder());
      controller.start();
      await _flush();
      expect(await controller.cancel(controller.order!), isTrue);
      await _flush();
      expect(orders.calls.single, (
        id: 'track-order',
        status: OrderStatus.cancelled,
        expected: OrderStatus.placed,
        by: SeedData.customer1Id,
      ));
      expect(controller.order!.status, OrderStatus.cancelled);
      expect(controller.canCancel, isFalse);
      expect(await controller.cancel(controller.order!), isFalse);
      expect(orders.calls, hasLength(1));
    },
  );

  test('a competing cook acceptance makes the confirmation stale', () async {
    await orders.create(trackingOrder());
    controller.start();
    await _flush();
    final before = controller.order!;
    await orders.create(trackingOrder(status: OrderStatus.accepted));
    await _flush();
    expect(await controller.cancel(before), isFalse);
    expect(controller.cancelError, TrackingFailure.stale);
    expect(orders.calls, isEmpty);
    expect(controller.order!.status, OrderStatus.accepted);
  });

  test(
    'duplicate requests are blocked and no optimistic cancellation is shown',
    () async {
      await orders.create(trackingOrder());
      controller.start();
      await _flush();
      orders.gate = Completer<void>();
      final pending = controller.cancel(controller.order!);
      expect(controller.isCancelling, isTrue);
      expect(controller.order!.status, OrderStatus.placed);
      expect(controller.canCancel, isFalse);
      expect(await controller.cancel(controller.order!), isFalse);
      expect(orders.calls, hasLength(1));
      orders.gate!.complete();
      expect(await pending, isTrue);
      await _flush();
      expect(controller.order!.status, OrderStatus.cancelled);
    },
  );

  test(
    'network and server conflict errors keep authoritative status unchanged',
    () async {
      await orders.create(trackingOrder());
      controller.start();
      await _flush();
      for (final code in {
        'unavailable': TrackingFailure.network,
        'failed-precondition': TrackingFailure.stale,
        'permission-denied': TrackingFailure.unavailable,
      }.entries) {
        orders.failure = FirebaseFunctionsException(
          code: code.key,
          message: 'failed',
        );
        expect(await controller.cancel(controller.order!), isFalse);
        expect(controller.cancelError, code.value);
        expect(controller.order!.status, OrderStatus.placed);
        expect(controller.isCancelling, isFalse);
      }
      orders.failure = null;
      expect(await controller.cancel(controller.order!), isTrue);
      expect(controller.cancelError, isNull);
    },
  );

  test(
    'a failed listener can restart without duplicate subscriptions',
    () async {
      orders.failWatch = true;
      controller.start();
      await _flush();
      expect(controller.loadError, TrackingFailure.network);
      expect(controller.loading, isFalse);
      await orders.create(trackingOrder());
      orders.failWatch = false;
      controller.start();
      await _flush();
      expect(controller.loadError, isNull);
      expect(controller.order!.id, 'track-order');
      expect(orders.activeWatches, 1);
    },
  );

  test('permission loss clears previously visible order data', () async {
    orders.documentEvents = StreamController<Order?>.broadcast();
    controller.start();
    orders.documentEvents!.add(trackingOrder());
    await _flush();
    expect(controller.order, isNotNull);
    orders.documentEvents!.addError(
      FirebaseFunctionsException(code: 'permission-denied', message: 'denied'),
    );
    await _flush();
    expect(controller.order, isNull);
    expect(controller.loadError, TrackingFailure.unavailable);
    expect(controller.canCancel, isFalse);
  });

  test('disposing a screen detaches its listener and ignores a late request failure', () async {
    await orders.create(trackingOrder());
    controller.start();
    await _flush();
    orders.gate = Completer<void>();
    orders.failure = FirebaseFunctionsException(
      code: 'unavailable',
      message: 'offline',
    );
    final pending = controller.cancel(controller.order!);
    controller.dispose();
    // Replace the disposed controller for shared teardown.
    controller = OrderTrackingController(
      repository: orders,
      orderId: 'other',
      customerId: SeedData.customer1Id,
    );
    orders.gate!.complete();
    expect(await pending, isFalse);
    await _flush();
    expect(orders.activeWatches, 0);
  });
}
