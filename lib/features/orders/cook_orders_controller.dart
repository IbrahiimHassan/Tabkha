import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';

enum CookOrderTab { newOrders, active, done }

enum CookOrderAction {
  accept(OrderStatus.accepted),
  reject(OrderStatus.rejected),
  prepare(OrderStatus.preparing),
  ready(OrderStatus.ready),
  dispatch(OrderStatus.outForDelivery),
  pickUp(OrderStatus.pickedUp),
  deliver(OrderStatus.delivered);

  const CookOrderAction(this.status);
  final OrderStatus status;
}

enum CookOrderFailure {
  network,
  stale,
  unauthenticated,
  permission,
  missing,
  unknown,
}

/// Presentation choices mirror IS-10; authorization remains on the server.
List<CookOrderAction> cookOrderActions(Order order) => switch (order.status) {
  OrderStatus.placed => [CookOrderAction.reject, CookOrderAction.accept],
  OrderStatus.accepted => [CookOrderAction.prepare],
  OrderStatus.preparing => [CookOrderAction.ready],
  OrderStatus.ready => switch (order.deliveryType) {
    'delivery' => [CookOrderAction.dispatch],
    'pickup' => [CookOrderAction.pickUp],
    _ => [],
  },
  OrderStatus.outForDelivery when order.deliveryType == 'delivery' => [
    CookOrderAction.deliver,
  ],
  OrderStatus.pickedUp when order.deliveryType == 'pickup' => [
    CookOrderAction.deliver,
  ],
  _ => [],
};

CookOrderTab cookOrderTab(OrderStatus status) => switch (status) {
  OrderStatus.placed => CookOrderTab.newOrders,
  OrderStatus.accepted ||
  OrderStatus.preparing ||
  OrderStatus.ready ||
  OrderStatus.outForDelivery ||
  OrderStatus.pickedUp => CookOrderTab.active,
  _ => CookOrderTab.done,
};

class CookOrdersController extends ChangeNotifier {
  CookOrdersController(this.repository);

  final OrderRepository repository;
  StreamSubscription<List<Order>>? _subscription;
  String? _vendorId;
  int _revision = 0;
  bool _disposed = false;
  List<Order> _orders = const [];
  final _busy = <String>{};
  final _actionErrors = <String, CookOrderFailure>{};

  bool loading = false;
  CookOrderFailure? streamError;
  String? get vendorId => _vendorId;
  List<Order> get orders => List.unmodifiable(_orders);
  bool isBusy(String id) => _busy.contains(id);
  CookOrderFailure? actionError(String id) => _actionErrors[id];

  Order? find(String id) => _orders.where((o) => o.id == id).firstOrNull;

  List<Order> ordersFor(CookOrderTab tab) {
    final result = _orders.where((o) => cookOrderTab(o.status) == tab).toList();
    result.sort((a, b) {
      final date = tab == CookOrderTab.newOrders
          ? a.createdAt.compareTo(b.createdAt)
          : b.updatedAt.compareTo(a.updatedAt);
      return date == 0 ? a.id.compareTo(b.id) : date;
    });
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Called with null on logout, role change, suspension or lost verification.
  Future<void> setVendor(String? id, {bool force = false}) async {
    if (_disposed || (!force && id == _vendorId)) return;
    final revision = ++_revision;
    final previous = _subscription;
    _subscription = null;
    _vendorId = id;
    _orders = const [];
    _busy.clear();
    _actionErrors.clear();
    streamError = null;
    loading = id != null;
    _notify();
    // Revision checks discard old events; a slow cancellation must not delay
    // the next user's listener or a retry after a closed/erroring stream.
    unawaited(previous?.cancel());
    if (_disposed || revision != _revision || id == null) return;
    try {
      _subscription = repository
          .watchForVendor(id)
          .listen(
            (orders) {
              if (_disposed || revision != _revision) return;
              // Also filter locally: custom/mock repositories cannot leak a queue.
              _orders = orders.where((o) => o.vendorId == id).toList();
              loading = false;
              streamError = null;
              _notify();
            },
            onError: (Object error) {
              if (_disposed || revision != _revision) return;
              loading = false;
              streamError = _failure(error);
              _notify();
            },
          );
    } catch (error) {
      if (_disposed || revision != _revision) return;
      loading = false;
      streamError = _failure(error);
      _notify();
    }
  }

  Future<void> retry() => setVendor(_vendorId, force: true);

  Future<bool> act(Order order, CookOrderAction action) async {
    if (_disposed || isBusy(order.id)) return false;
    if (_vendorId == null || order.vendorId != _vendorId) return false;
    if (loading || streamError != null) return false;
    final current = find(order.id);
    if (current == null ||
        current.status != order.status ||
        !cookOrderActions(current).contains(action)) {
      _actionErrors[order.id] = CookOrderFailure.stale;
      _notify();
      return false;
    }
    final revision = _revision;
    _busy.add(order.id);
    _actionErrors.remove(order.id);
    _notify();
    try {
      await repository.updateStatus(
        order.id,
        action.status,
        expectedStatus: order.status,
        by: _vendorId, // Local mocks only; Firebase derives the actor from auth.
      );
      // A pickup order is complete the moment the customer collects it, so the
      // cook's last tap is "Picked up": the order then moves to delivered by
      // itself. If that second step fails the order stays at picked up and the
      // "Mark delivered" button reappears as a retry.
      if (action == CookOrderAction.pickUp && order.deliveryType == 'pickup') {
        await repository.updateStatus(
          order.id,
          OrderStatus.delivered,
          expectedStatus: OrderStatus.pickedUp,
          by: _vendorId,
        );
      }
      return !_disposed && revision == _revision;
    } catch (error) {
      if (!_disposed && revision == _revision) {
        _actionErrors[order.id] = _failure(error);
      }
      return false;
    } finally {
      if (!_disposed && revision == _revision) {
        _busy.remove(order.id);
        _notify();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

CookOrderFailure _failure(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'unavailable' ||
      'deadline-exceeded' ||
      'network-request-failed' => CookOrderFailure.network,
      'failed-precondition' || 'aborted' => CookOrderFailure.stale,
      'unauthenticated' => CookOrderFailure.unauthenticated,
      'permission-denied' => CookOrderFailure.permission,
      'not-found' => CookOrderFailure.missing,
      _ => CookOrderFailure.unknown,
    };
  }
  if (error is StateError) return CookOrderFailure.stale;
  return CookOrderFailure.unknown;
}
