import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:hive/hive.dart';

import '../models/checkout.dart';
import '../models/enums.dart';
import '../models/order.dart';
import 'order_repository.dart';

/// Persistent mock orders, or an in-memory store when no box is supplied.
/// A record contains an Order map and separate checkout information.
class LocalOrderRepository implements OrderRepository {
  LocalOrderRepository({this.box});

  final Box<dynamic>? box;
  final _memory = <String, Map<String, dynamic>>{};
  final _changes = StreamController<void>.broadcast();
  bool _disposed = false;

  Map<String, dynamic>? _record(String id) {
    final value = box == null ? _memory[id] : box!.get(id);
    return value == null ? null : Map<String, dynamic>.from(value as Map);
  }

  Order? _read(String id) {
    final record = _record(id);
    return record == null
        ? null
        : Order.fromMap(Map<String, dynamic>.from(record['order'] as Map));
  }

  List<Order> _all() =>
      (box?.keys ?? _memory.keys)
          .whereType<String>()
          .map(_read)
          .whereType<Order>()
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> _write(String id, Map<String, dynamic> record) async {
    // Storage-specific encoding stays here, outside the shared model.
    final value = _hiveValue(record) as Map<String, dynamic>;
    if (box == null) {
      _memory[id] = value;
    } else {
      await box!.put(id, value);
    }
    if (!_disposed) _changes.add(null);
  }

  Future<void> saveCheckout(CheckoutReceipt receipt) => _write(
    receipt.order.id,
    {'order': receipt.order.toMap(), 'checkout': receipt.detailsToMap()},
  );

  Future<CheckoutReceipt?> getReceipt(String id) async {
    final order = _read(id);
    final details = _record(id)?['checkout'];
    if (order == null || details == null) return null;
    return CheckoutReceipt.fromOrder(
      order,
      Map<String, dynamic>.from(details as Map),
    );
  }

  @override
  Future<Order?> get(String id) async => _read(id);

  @override
  Future<void> create(Order order) =>
      _write(order.id, {...?_record(order.id), 'order': order.toMap()});

  Stream<T> _watch<T>(T Function() read) => Stream<T>.multi((events) {
    final sub = _changes.stream.listen(
      (_) => events.add(read()),
      onError: events.addError,
      onDone: events.close,
    );
    events.add(read());
    events.onCancel = sub.cancel;
  });

  @override
  Stream<Order?> watch(String id) => _watch(() => _read(id));

  @override
  Stream<List<Order>> watchForCustomer(String customerId) =>
      _watch(() => _all().where((o) => o.customerId == customerId).toList());

  @override
  Stream<List<Order>> watchForVendor(String vendorId) =>
      _watch(() => _all().where((o) => o.vendorId == vendorId).toList());

  @override
  Future<void> updateStatus(
    String orderId,
    OrderStatus status, {
    required OrderStatus expectedStatus,
    String? by,
  }) async {
    final order = _read(orderId);
    if (order == null) throw StateError('Order not found.');
    if (order.status == status &&
        order.statusHistory.length >= 2 &&
        order.statusHistory.last.by == by &&
        order.statusHistory[order.statusHistory.length - 2].status ==
            expectedStatus) {
      return;
    }
    if (order.status != expectedStatus) {
      throw StateError(
        'The order has changed. Refresh it before trying again.',
      );
    }
    final now = DateTime.now();
    await create(
      order.copyWith(
        status: status,
        updatedAt: now,
        statusHistory: [
          ...order.statusHistory,
          StatusEntry(status: status, at: now, by: by),
        ],
      ),
    );
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_changes.close());
  }
}

Object? _hiveValue(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is Map) {
    return value.map((key, item) => MapEntry(key as String, _hiveValue(item)));
  }
  if (value is List) return value.map(_hiveValue).toList();
  return value;
}
