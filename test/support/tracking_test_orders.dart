import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/seed_data.dart';

Order trackingOrder({
  String id = 'track-order',
  String customerId = SeedData.customer1Id,
  String deliveryType = 'delivery',
  String paymentMethod = 'cash',
  OrderStatus status = OrderStatus.placed,
}) {
  final at = DateTime(2026, 12, 6, 12);
  final stages = [
    OrderStatus.placed,
    OrderStatus.accepted,
    OrderStatus.preparing,
    OrderStatus.ready,
    deliveryType == 'delivery'
        ? OrderStatus.outForDelivery
        : OrderStatus.pickedUp,
    OrderStatus.delivered,
    OrderStatus.rated,
  ];
  final history =
      status == OrderStatus.cancelled || status == OrderStatus.rejected
      ? [OrderStatus.placed, status]
      : stages.take(stages.indexOf(status) + 1).toList();
  return Order(
    id: id,
    customerId: customerId,
    vendorId: SeedData.verifiedCookId,
    items: const [
      OrderItem(
        dishId: 'dish_1',
        name: 'Stuffed cabbage',
        price: 90,
        quantity: 2,
      ),
    ],
    subtotal: 180,
    commission: 18,
    total: deliveryType == 'delivery' ? 195 : 180,
    paymentMethod: paymentMethod,
    deliveryType: deliveryType,
    status: status,
    statusHistory: [
      for (var i = 0; i < history.length; i++)
        StatusEntry(
          status: history[i],
          at: at.add(Duration(minutes: i * 5)),
          by: i == 0 ? customerId : SeedData.verifiedCookId,
        ),
    ],
    createdAt: at,
    updatedAt: at.add(Duration(minutes: (history.length - 1) * 5)),
  );
}

class TrackingTestOrders extends LocalOrderRepository {
  final calls =
      <({String id, OrderStatus status, OrderStatus expected, String? by})>[];
  final watchedIds = <String>[];
  int activeWatches = 0;
  Object? failure;
  Completer<void>? gate;
  bool failWatch = false;
  StreamController<Order?>? documentEvents;

  @override
  Stream<Order?> watch(String id) {
    watchedIds.add(id);
    final source = failWatch
        ? Stream<Order?>.error(
            FirebaseFunctionsException(code: 'unavailable', message: 'offline'),
          )
        : documentEvents?.stream ?? super.watch(id);
    return Stream<Order?>.multi((events) {
      activeWatches++;
      final sub = source.listen(
        events.add,
        onError: events.addError,
        onDone: events.close,
      );
      events.onCancel = () async {
        activeWatches--;
        await sub.cancel();
      };
    });
  }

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
