import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';

enum TrackingFailure { network, stale, unavailable, unknown }

bool isTrackingFinished(OrderStatus status) => switch (status) {
  OrderStatus.delivered ||
  OrderStatus.rated ||
  OrderStatus.rejected ||
  OrderStatus.cancelled => true,
  _ => false,
};

List<OrderStatus> trackingStages(String deliveryType) => [
  OrderStatus.placed,
  OrderStatus.accepted,
  OrderStatus.preparing,
  OrderStatus.ready,
  if (deliveryType == 'delivery')
    OrderStatus.outForDelivery
  else
    OrderStatus.pickedUp,
  OrderStatus.delivered,
];

/// One customer's subscription to one order. All writes go through IS-10.
class OrderTrackingController extends ChangeNotifier {
  OrderTrackingController({
    required this.repository,
    required this.orderId,
    required this.customerId,
  });

  final OrderRepository repository;
  final String orderId;
  final String customerId;
  StreamSubscription<Order?>? _subscription;
  Order? _order;
  bool _disposed = false;
  int _revision = 0;
  bool loading = true;
  bool isCancelling = false;
  TrackingFailure? loadError;
  TrackingFailure? cancelError;

  Order? get order => _order;
  bool get canCancel =>
      !loading &&
      loadError == null &&
      !isCancelling &&
      _order?.status == OrderStatus.placed;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    if (_disposed) return;
    final revision = ++_revision;
    unawaited(_subscription?.cancel());
    _subscription = null;
    loading = true;
    loadError = null;
    cancelError = null;
    _notify();
    try {
      _subscription = repository
          .watch(orderId)
          .listen(
            (value) {
              if (_disposed || revision != _revision) return;
              // Identical unavailable state for missing and other customers' orders.
              _order = value?.id == orderId && value?.customerId == customerId
                  ? value
                  : null;
              loading = false;
              loadError = null;
              _notify();
            },
            onError: (Object error) {
              if (_disposed || revision != _revision) return;
              loading = false;
              loadError = trackingFailure(error);
              if (loadError == TrackingFailure.unavailable) _order = null;
              _notify();
            },
          );
    } catch (error) {
      if (_disposed || revision != _revision) return;
      loading = false;
      loadError = trackingFailure(error);
      if (loadError == TrackingFailure.unavailable) _order = null;
      _notify();
    }
  }

  Future<bool> cancel(Order expected) async {
    if (_disposed || isCancelling) return false;
    if (expected.id != orderId || expected.customerId != customerId) {
      return false;
    }
    if (loading || loadError != null) return false;
    if (_order?.id != expected.id ||
        _order?.status != OrderStatus.placed ||
        expected.status != OrderStatus.placed) {
      cancelError = TrackingFailure.stale;
      _notify();
      return false;
    }
    isCancelling = true;
    cancelError = null;
    _notify();
    try {
      await repository.updateStatus(
        orderId,
        OrderStatus.cancelled,
        expectedStatus: OrderStatus.placed,
        by: customerId, // Used only by mocks. Firebase uses the authenticated UID.
      );
      return !_disposed;
    } catch (error) {
      if (!_disposed) cancelError = trackingFailure(error);
      return false;
    } finally {
      if (!_disposed) {
        isCancelling = false;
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

TrackingFailure trackingFailure(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'unavailable' ||
      'deadline-exceeded' ||
      'network-request-failed' => TrackingFailure.network,
      'failed-precondition' || 'aborted' => TrackingFailure.stale,
      'permission-denied' ||
      'unauthenticated' ||
      'not-found' => TrackingFailure.unavailable,
      _ => TrackingFailure.unknown,
    };
  }
  if (error is StateError) return TrackingFailure.stale;
  return TrackingFailure.unknown;
}
