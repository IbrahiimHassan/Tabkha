import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/orders/order_history_controller.dart';
import 'package:tabkha/features/orders/order_tracking_controller.dart';

import '../../support/tracking_test_orders.dart';

class _HistoryOrders extends LocalOrderRepository {
  final events = StreamController<List<Order>>.broadcast();
  int watches = 0;
  final customers = <String>[];

  @override
  Stream<List<Order>> watchForCustomer(String customerId) {
    customers.add(customerId);
    return Stream<List<Order>>.multi((out) {
      watches++;
      final sub = events.stream.listen(out.add, onError: out.addError);
      out.onCancel = () async {
        watches--;
        await sub.cancel();
      };
    });
  }
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late _HistoryOrders orders;
  late OrderHistoryController history;
  setUp(() {
    orders = _HistoryOrders();
    history = OrderHistoryController(
      repository: orders,
      customerId: SeedData.customer1Id,
    );
  });
  tearDown(() async {
    history.dispose();
    orders.dispose();
    await orders.events.close();
  });

  test(
    'scopes the query, rejects foreign snapshots, partitions every status',
    () async {
      history.start();
      orders.events.add([
        for (final status in OrderStatus.values)
          trackingOrder(id: status.value, status: status),
        trackingOrder(
          id: 'foreign',
          customerId: SeedData.customer2Id,
          status: OrderStatus.delivered,
        ),
      ]);
      await _flush();
      expect(orders.customers, [SeedData.customer1Id]);
      expect(history.loading, isFalse);
      expect(history.past.map((o) => o.status).toSet(), {
        OrderStatus.delivered,
        OrderStatus.rated,
        OrderStatus.rejected,
        OrderStatus.cancelled,
      });
      expect(history.active, hasLength(6));
      expect(history.past.any((o) => o.id == 'foreign'), isFalse);
      expect(history.visible, history.past);
      history.select(OrderHistoryTab.active);
      expect(history.visible, history.active);
    },
  );

  test(
    'sorts newest first with stable identifiers for matching dates',
    () async {
      final old = trackingOrder(id: 'old', status: OrderStatus.delivered);
      final recentAt = old.createdAt.add(const Duration(days: 1));
      Order recent(String id) => Order(
        id: id,
        customerId: old.customerId,
        vendorId: old.vendorId,
        items: old.items,
        subtotal: old.subtotal,
        commission: old.commission,
        total: old.total,
        status: old.status,
        createdAt: recentAt,
        updatedAt: recentAt,
      );
      history.start();
      orders.events.add([old, recent('z'), recent('a')]);
      await _flush();
      expect(history.past.map((o) => o.id), ['a', 'z', 'old']);
    },
  );

  test('live completion moves a purchase to past orders', () async {
    history.start();
    orders.events.add([trackingOrder()]);
    await _flush();
    expect(history.active, hasLength(1));
    expect(history.past, isEmpty);
    orders.events.add([trackingOrder(status: OrderStatus.delivered)]);
    await _flush();
    expect(history.active, isEmpty);
    expect(history.past.single.id, 'track-order');
  });

  test(
    'network failure retries once and permission loss clears purchases',
    () async {
      history.start();
      orders.events.add([trackingOrder(status: OrderStatus.delivered)]);
      await _flush();
      orders.events.addError(
        FirebaseFunctionsException(code: 'unavailable', message: 'offline'),
      );
      await _flush();
      expect(history.error, TrackingFailure.network);
      expect(history.past, hasLength(1));
      history.start();
      await _flush();
      expect(orders.watches, 1);
      orders.events.add([trackingOrder(status: OrderStatus.delivered)]);
      await _flush();
      expect(history.error, isNull);
      orders.events.addError(
        FirebaseFunctionsException(
          code: 'permission-denied',
          message: 'denied',
        ),
      );
      await _flush();
      expect(history.error, TrackingFailure.unavailable);
      expect(history.past, isEmpty);
    },
  );

  test('disposing detaches the history subscription', () async {
    history.start();
    await _flush();
    expect(orders.watches, 1);
    history.dispose();
    history = OrderHistoryController(repository: orders, customerId: 'unused');
    await _flush();
    expect(orders.watches, 0);
    orders.events.add([trackingOrder()]);
    await _flush();
    expect(history.active, isEmpty);
  });
}
