import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';
import 'order_tracking_controller.dart';

enum OrderHistoryTab { active, past }

/// Customer-scoped history. Status and purchase snapshots come from orders.
class OrderHistoryController extends ChangeNotifier {
  OrderHistoryController({required this.repository, required this.customerId});

  final OrderRepository repository;
  final String customerId;
  StreamSubscription<List<Order>>? _subscription;
  List<Order> _orders = const [];
  int _revision = 0;
  bool _disposed = false;
  bool loading = true;
  TrackingFailure? error;
  OrderHistoryTab tab = OrderHistoryTab.past;
  String? reorderingOrder;

  bool beginReorder(String orderId) {
    if (_disposed || reorderingOrder != null) return false;
    reorderingOrder = orderId;
    notifyListeners();
    return true;
  }

  void finishReorder() {
    if (_disposed) return;
    reorderingOrder = null;
    notifyListeners();
  }

  List<Order> get active => List.unmodifiable(
    _orders.where((order) => !isTrackingFinished(order.status)),
  );
  List<Order> get past => List.unmodifiable(
    _orders.where((order) => isTrackingFinished(order.status)),
  );
  List<Order> get visible => tab == OrderHistoryTab.past ? past : active;

  void select(OrderHistoryTab value) {
    if (_disposed || value == tab) return;
    tab = value;
    notifyListeners();
  }

  void start() {
    if (_disposed) return;
    final revision = ++_revision;
    unawaited(_subscription?.cancel());
    _subscription = null;
    loading = true;
    error = null;
    notifyListeners();
    void failed(Object failure) {
      if (_disposed || revision != _revision) return;
      error = trackingFailure(failure);
      // Remove snapshots when access is revoked instead of showing stale data.
      if (error == TrackingFailure.unavailable) _orders = const [];
      loading = false;
      notifyListeners();
    }

    try {
      _subscription = repository.watchForCustomer(customerId).listen((orders) {
        if (_disposed || revision != _revision) return;
        _orders =
            orders.where((order) => order.customerId == customerId).toList()
              ..sort((a, b) {
                final time = b.createdAt.compareTo(a.createdAt);
                return time == 0 ? a.id.compareTo(b.id) : time;
              });
        loading = false;
        error = null;
        notifyListeners();
      }, onError: failed);
    } catch (failure) {
      failed(failure);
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
