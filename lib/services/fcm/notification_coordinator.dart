import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';
import '../../features/auth/session.dart';
import 'push_notification_service.dart';

enum NotificationTargetKind { cookOrder, customerOrder, vendorStatus }

class NotificationTarget {
  const NotificationTarget(this.kind, [this.orderId]);
  final NotificationTargetKind kind;
  final String? orderId;
}

class NotificationIntent {
  const NotificationIntent({
    required this.message,
    required this.eventId,
    required this.kind,
    this.recipientId,
    this.orderId,
    this.status,
    this.occurredAt,
  });
  final PushMessage message;
  final String eventId;
  final NotificationTargetKind kind;
  final String? recipientId;
  final String? orderId;
  final String? status;
  final DateTime? occurredAt;

  static NotificationIntent? parse(PushMessage message) {
    final d = message.data;
    if (d['type'] == 'vendor_status') {
      if (!['verified', 'rejected', 'suspended'].contains(d['status'])) {
        return null;
      }
      return NotificationIntent(
        message: message,
        eventId: message.messageId ?? 'vendor:${d['status']}',
        kind: NotificationTargetKind.vendorStatus,
        recipientId: d['recipientId'] is String ? d['recipientId'] : null,
        status: d['status'],
      );
    }
    final kind = switch (d['type']) {
      'order_created' => NotificationTargetKind.cookOrder,
      'order_status' => NotificationTargetKind.customerOrder,
      _ => null,
    };
    final eventId = d['eventId'];
    final recipient = d['recipientId'];
    final orderId = d['orderId'];
    final status = d['status'];
    final time = d['occurredAt'];
    if (kind == null ||
        eventId is! String ||
        eventId.isEmpty ||
        recipient is! String ||
        recipient.isEmpty ||
        orderId is! String ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(orderId) ||
        status is! String ||
        !OrderStatus.values.any((s) => s.value == status) ||
        time is! String ||
        DateTime.tryParse(time) == null) {
      return null;
    }
    return NotificationIntent(
      message: message,
      eventId: eventId,
      kind: kind,
      recipientId: recipient,
      orderId: orderId,
      status: status,
      occurredAt: DateTime.parse(time),
    );
  }
}

/// Resolves notification intents using the current session and authoritative order.
/// Payloads never grant access or overwrite the displayed order status.
class NotificationCoordinator extends ChangeNotifier {
  NotificationCoordinator({
    required this.orders,
    required this.navigate,
    required this.unavailable,
  });
  final OrderRepository orders;
  final void Function(NotificationTarget target) navigate;
  final VoidCallback unavailable;
  SessionState _session = const SessionState.unknown();
  NotificationIntent? banner;
  NotificationIntent? _pending;
  final _shown = <String>{};
  final _opened = <String>{};
  final _latest = <String, DateTime>{};
  int _generation = 0;
  int _openSequence = 0;
  bool _disposed = false;

  String _key(SessionState s) =>
      '${s.status}:${s.user?.uid}:${s.user?.role}:'
      '${s.vendor?.verificationStatus}:${s.vendor?.isVerified}';

  void setSession(SessionState session) {
    if (_disposed || _key(session) == _key(_session)) return;
    final previousUid = _session.user?.uid;
    _session = session;
    ++_generation;
    if (previousUid != session.user?.uid) {
      banner = null;
      _shown.clear();
      _opened.clear();
      _latest.clear();
      // Clear old-account work on logout, while retaining a cold-start login intent.
      if (previousUid != null) _pending = null;
      notifyListeners();
    }
    if (banner != null && !_matches(banner!)) {
      banner = null;
      notifyListeners();
    }
    unawaited(_drain());
  }

  bool _matches(NotificationIntent intent) {
    final user = _session.user;
    if (!_session.isSignedIn || user == null) return false;
    if (intent.recipientId != null && intent.recipientId != user.uid) {
      return false;
    }
    return switch (intent.kind) {
      NotificationTargetKind.customerOrder => user.role == UserRole.customer,
      NotificationTargetKind.cookOrder =>
        user.role == UserRole.cook &&
            _session.vendor?.isVerified == true &&
            _session.vendor?.verificationStatus == VerificationStatus.verified,
      NotificationTargetKind.vendorStatus => user.role == UserRole.cook,
    };
  }

  bool _owns(NotificationIntent intent, Order order) =>
      intent.kind == NotificationTargetKind.cookOrder
      ? order.vendorId == _session.user?.uid
      : order.customerId == _session.user?.uid;

  Future<void> receive(PushMessage message) async {
    final intent = NotificationIntent.parse(message);
    if (intent == null ||
        !_matches(intent) ||
        _shown.contains(intent.eventId)) {
      return;
    }
    final generation = _generation;
    if (intent.orderId != null) {
      try {
        final order = await orders.get(intent.orderId!);
        if (_disposed ||
            generation != _generation ||
            order == null ||
            !_owns(intent, order) ||
            order.status.value != intent.status) {
          return;
        }
      } catch (_) {
        return;
      }
      final latest = _latest[intent.orderId];
      if (latest != null && intent.occurredAt!.isBefore(latest)) return;
      _latest[intent.orderId!] = intent.occurredAt!;
    }
    if (_disposed || generation != _generation || !_matches(intent)) return;
    _shown.add(intent.eventId);
    banner = intent;
    notifyListeners();
  }

  Future<void> open(PushMessage message) async {
    final intent = NotificationIntent.parse(message);
    if (_disposed || intent == null || _opened.contains(intent.eventId)) return;
    _pending = intent;
    ++_openSequence;
    await _drain();
  }

  Future<void> _drain() async {
    final intent = _pending;
    if (_disposed || intent == null || !_session.isSignedIn) return;
    _pending = null;
    if (!_matches(intent)) return;
    final generation = _generation;
    final sequence = _openSequence;
    if (intent.orderId != null) {
      try {
        final order = await orders.get(intent.orderId!);
        if (_disposed ||
            generation != _generation ||
            sequence != _openSequence) {
          return;
        }
        if (order == null || !_owns(intent, order)) {
          unavailable();
          return;
        }
      } catch (_) {
        if (!_disposed &&
            generation == _generation &&
            sequence == _openSequence) {
          unavailable();
        }
        return;
      }
    }
    if (_disposed ||
        generation != _generation ||
        sequence != _openSequence ||
        !_matches(intent) ||
        !_opened.add(intent.eventId)) {
      return;
    }
    dismiss();
    navigate(NotificationTarget(intent.kind, intent.orderId));
  }

  void dismiss() {
    if (_disposed || banner == null) return;
    banner = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    super.dispose();
  }
}
