import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/features/orders/cook_orders_controller.dart';

Order testOrder({
  String id = 'order',
  String vendor = 'cook',
  String delivery = 'pickup',
  OrderStatus status = OrderStatus.placed,
  DateTime? created,
}) {
  final at = created ?? DateTime(2026, 12, 6, 12);
  return Order(
    id: id,
    customerId: 'customer',
    vendorId: vendor,
    items: const [
      OrderItem(dishId: 'dish', name: 'Koshari', price: 45, quantity: 2),
    ],
    subtotal: 90,
    commission: 9,
    total: 90,
    deliveryType: delivery,
    status: status,
    statusHistory: [StatusEntry(status: status, at: at, by: 'customer')],
    createdAt: at,
    updatedAt: at,
  );
}

class RecordingOrders extends LocalOrderRepository {
  final calls =
      <({String id, OrderStatus status, OrderStatus expected, String? by})>[];
  Completer<void>? gate;
  Object? failure;
  StreamController<List<Order>>? events;

  @override
  Stream<List<Order>> watchForVendor(String vendorId) =>
      events?.stream ?? super.watchForVendor(vendorId);

  @override
  Future<void> updateStatus(
    String orderId,
    OrderStatus status, {
    required OrderStatus expectedStatus,
    String? by,
  }) async {
    calls.add((id: orderId, status: status, expected: expectedStatus, by: by));
    await gate?.future;
    if (failure != null) throw failure!;
    await super.updateStatus(
      orderId,
      status,
      expectedStatus: expectedStatus,
      by: by,
    );
  }
}

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  late RecordingOrders repository;
  late CookOrdersController controller;

  setUp(() {
    repository = RecordingOrders();
    controller = CookOrdersController(repository);
  });
  tearDown(() async {
    controller.dispose();
    repository.dispose();
    await repository.events?.close();
  });

  test(
    'live queue isolates the cook and prioritizes older unanswered orders',
    () async {
      await repository.create(
        testOrder(id: 'later', created: DateTime(2026, 12, 6, 13)),
      );
      await repository.create(testOrder(id: 'earlier'));
      await repository.create(testOrder(id: 'other', vendor: 'another-cook'));
      await controller.setVendor('cook');
      await flush();
      expect(controller.ordersFor(CookOrderTab.newOrders).map((o) => o.id), [
        'earlier',
        'later',
      ]);
      await repository.create(
        testOrder(id: 'incoming', created: DateTime(2026, 12, 6, 14)),
      );
      await flush();
      expect(controller.orders, hasLength(3));
      expect(controller.find('other'), isNull);
      await controller.setVendor(null);
      expect(controller.orders, isEmpty);
      await repository.create(testOrder(id: 'after-logout'));
      await flush();
      expect(controller.orders, isEmpty);
    },
  );

  test('delivery progresses from new to active to done: dispatch, then delivered', () async {
    await repository.create(testOrder(delivery: 'delivery'));
    await controller.setVendor('cook');
    await flush();
    for (final action in [
      CookOrderAction.accept,
      CookOrderAction.prepare,
      CookOrderAction.ready,
      CookOrderAction.dispatch,
      CookOrderAction.deliver,
    ]) {
      final before = controller.find('order')!;
      expect(await controller.act(before, action), isTrue);
      await flush();
      expect(controller.find('order')!.status, action.status);
      expect(repository.calls.last.expected, before.status);
      expect(repository.calls.last.by, 'cook');
    }
    expect(controller.ordersFor(CookOrderTab.newOrders), isEmpty);
    expect(controller.ordersFor(CookOrderTab.active), isEmpty);
    expect(controller.ordersFor(CookOrderTab.done).single.id, 'order');
    expect(cookOrderActions(controller.find('order')!), isEmpty);
  });

  test('pickup ends at "Picked up": the order is completed by that one tap', () async {
    await repository.create(testOrder(delivery: 'pickup'));
    await controller.setVendor('cook');
    await flush();
    for (final action in [
      CookOrderAction.accept,
      CookOrderAction.prepare,
      CookOrderAction.ready,
    ]) {
      expect(await controller.act(controller.find('order')!, action), isTrue);
      await flush();
    }
    // The only handoff offered for a pickup order is "Picked up".
    expect(cookOrderActions(controller.find('order')!), [CookOrderAction.pickUp]);
    expect(await controller.act(controller.find('order')!, CookOrderAction.pickUp), isTrue);
    await flush();

    // Picked up, then delivered straight away (so the ledger and the customer's
    // review, which need "delivered", still work).
    expect(
      repository.calls.map((c) => c.status).toList().sublist(repository.calls.length - 2),
      [OrderStatus.pickedUp, OrderStatus.delivered],
    );
    expect(controller.find('order')!.status, OrderStatus.delivered);
    expect(controller.ordersFor(CookOrderTab.done).single.id, 'order');
    expect(cookOrderActions(controller.find('order')!), isEmpty);
  });

  test('busy guard prevents duplicate calls and never changes status optimistically', () async {
    await repository.create(testOrder());
    await controller.setVendor('cook');
    await flush();
    repository.gate = Completer<void>();
    final original = controller.find('order')!;
    final pending = controller.act(original, CookOrderAction.accept);
    expect(controller.isBusy('order'), isTrue);
    expect(controller.find('order')!.status, OrderStatus.placed);
    expect(await controller.act(original, CookOrderAction.accept), isFalse);
    expect(repository.calls, hasLength(1));
    repository.gate!.complete();
    await pending;
    await flush();
    expect(controller.isBusy('order'), isFalse);
    expect(controller.find('order')!.status, OrderStatus.accepted);
  });

  test('a competing cancellation makes the old action stale without issuing a write', () async {
    await repository.create(testOrder());
    await controller.setVendor('cook');
    await flush();
    final original = controller.find('order')!;
    await repository.create(original.copyWith(status: OrderStatus.cancelled));
    await flush();
    expect(await controller.act(original, CookOrderAction.accept), isFalse);
    expect(repository.calls, isEmpty);
    expect(controller.actionError('order'), CookOrderFailure.stale);
    expect(
      controller.ordersFor(CookOrderTab.done).single.status,
      OrderStatus.cancelled,
    );
  });

  test(
    'network failure keeps the order and permits retry of the same action',
    () async {
      await repository.create(testOrder());
      await controller.setVendor('cook');
      await flush();
      repository.failure = FirebaseFunctionsException(
        code: 'unavailable',
        message: 'offline',
      );
      expect(
        await controller.act(controller.find('order')!, CookOrderAction.accept),
        isFalse,
      );
      expect(controller.actionError('order'), CookOrderFailure.network);
      expect(controller.find('order')!.status, OrderStatus.placed);
      expect(controller.isBusy('order'), isFalse);
      repository.failure = null;
      expect(
        await controller.act(controller.find('order')!, CookOrderAction.accept),
        isTrue,
      );
      expect(controller.actionError('order'), isNull);
    },
  );

  test('server conflicts, authentication and permission errors preserve the status', () async {
    await repository.create(testOrder());
    await controller.setVendor('cook');
    await flush();
    for (final error in {
      'failed-precondition': CookOrderFailure.stale,
      'unauthenticated': CookOrderFailure.unauthenticated,
      'permission-denied': CookOrderFailure.permission,
    }.entries) {
      repository.failure = FirebaseFunctionsException(
        code: error.key,
        message: 'refused',
      );
      expect(
        await controller.act(controller.find('order')!, CookOrderAction.accept),
        isFalse,
      );
      expect(controller.actionError('order'), error.value);
      expect(controller.find('order')!.status, OrderStatus.placed);
    }
  });

  test('invalid transitions, wrong handoff and foreign orders never reach the repository', () async {
    await repository.create(testOrder(status: OrderStatus.ready));
    await controller.setVendor('cook');
    await flush();
    final current = controller.find('order')!;
    for (final action in [
      CookOrderAction.reject,
      CookOrderAction.dispatch,
      CookOrderAction.deliver,
    ]) {
      expect(await controller.act(current, action), isFalse);
    }
    expect(
      await controller.act(testOrder(vendor: 'other'), CookOrderAction.accept),
      isFalse,
    );
    expect(repository.calls, isEmpty);
  });

  test(
    'late in-flight errors after changing users cannot affect the new queue',
    () async {
      await repository.create(testOrder());
      await controller.setVendor('cook');
      await flush();
      repository.gate = Completer<void>();
      repository.failure = FirebaseFunctionsException(
        code: 'unavailable',
        message: 'offline',
      );
      final pending = controller.act(
        controller.find('order')!,
        CookOrderAction.accept,
      );
      await controller.setVendor('second-cook');
      await flush();
      repository.gate!.complete();
      expect(await pending, isFalse);
      expect(controller.vendorId, 'second-cook');
      expect(controller.orders, isEmpty);
      expect(controller.actionError('order'), isNull);
      expect(controller.isBusy('order'), isFalse);
    },
  );

  test('stream errors disable actions and local filtering rejects foreign snapshots', () async {
    repository.events = StreamController<List<Order>>.broadcast();
    await controller.setVendor('cook');
    repository.events!.add([
      testOrder(),
      testOrder(id: 'private', vendor: 'other'),
    ]);
    await flush();
    expect(controller.orders.single.id, 'order');
    repository.events!.addError(
      FirebaseFunctionsException(code: 'unavailable', message: 'offline'),
    );
    await flush();
    expect(controller.streamError, CookOrderFailure.network);
    expect(
      await controller.act(controller.find('order')!, CookOrderAction.accept),
      isFalse,
    );
    expect(repository.calls, isEmpty);
    repository.events!.add([testOrder()]);
    await flush();
    expect(controller.streamError, isNull);
    expect(controller.loading, isFalse);
  });
}
