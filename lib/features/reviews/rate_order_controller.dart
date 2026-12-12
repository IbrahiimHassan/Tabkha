import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/orders/order_repository.dart';
import '../../core/reviews/review_repository.dart';
import '../discovery/kitchen_source.dart';
import 'order_rated_marker.dart';
import 'review_highlights.dart';

enum RateStatus {
  loading,

  /// Ready to rate.
  form,

  /// Just submitted.
  thanks,

  /// A review for this order exists (read-only).
  reviewed,

  /// Not delivered yet (or cancelled / rejected).
  notDelivered,

  /// Another customer's order, or no such order.
  notYours,
  error,
}

/// State for Rate order (AL-8): once per delivered order, by its customer.
class RateOrderController extends ChangeNotifier {
  RateOrderController({
    required this.orderId,
    required this.uid,
    required this.customerName,
    required this.orders,
    required this.reviews,
    required this.kitchens,
    required this.marker,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final String orderId;
  final String? uid;

  /// The signed-in customer's account name (her first word is stored).
  final String customerName;
  final OrderRepository orders;
  final ReviewRepository reviews;
  final KitchenSource kitchens;
  final OrderRatedMarker marker;
  final DateTime Function() _now;

  RateStatus status = RateStatus.loading;
  Order? order;
  Vendor? kitchen;
  Review? review;

  int? rating;
  final Set<String> highlights = {};
  String comment = '';
  bool submitting = false;
  bool submitFailed = false;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool get canSubmit =>
      status == RateStatus.form && rating != null && !submitting;

  Future<void> load() async {
    status = RateStatus.loading;
    _notify();
    try {
      final o = await orders.get(orderId);
      if (_disposed) return;
      if (o == null || uid == null || o.customerId != uid) {
        status = RateStatus.notYours;
        _notify();
        return;
      }
      order = o;
      final existing = await findOrderReview(reviews, o);
      Vendor? v;
      try {
        v = await kitchens.fetch(o.vendorId);
      } catch (_) {
        v = null; // Header falls back to the item names.
      }
      if (_disposed) return;
      kitchen = v;
      if (existing != null) {
        review = existing;
        status = RateStatus.reviewed;
      } else if (o.status == OrderStatus.delivered) {
        status = RateStatus.form;
      } else if (o.status == OrderStatus.rated) {
        status = RateStatus.reviewed; // Review not readable: header only.
      } else {
        status = RateStatus.notDelivered;
      }
    } catch (_) {
      if (_disposed) return;
      status = RateStatus.error;
    }
    _notify();
  }

  void setRating(int stars) {
    if (status != RateStatus.form || stars < 1 || stars > 5) return;
    rating = stars;
    _notify();
  }

  void toggleHighlight(String key) {
    if (status != RateStatus.form || !kReviewHighlights.contains(key)) return;
    if (!highlights.remove(key)) highlights.add(key);
    _notify();
  }

  void setComment(String text) {
    comment = text.length > kReviewCommentMax
        ? text.substring(0, kReviewCommentMax)
        : text;
  }

  /// The review that would be saved (doc id == order id).
  Review buildReview() => Review(
    id: orderId,
    orderId: orderId,
    customerId: uid!,
    vendorId: order!.vendorId,
    rating: rating!,
    comment: comment.trim(),
    createdAt: _now(),
    customerName: reviewerFirstName(customerName),
    highlights: [
      for (final k in kReviewHighlights)
        if (highlights.contains(k)) k,
    ],
  );

  /// Returns true when saved.
  Future<bool> submit() async {
    if (!canSubmit) return false;
    submitting = true;
    submitFailed = false;
    _notify();
    try {
      // Once per order, even where the repository would overwrite.
      final existing = await findOrderReview(reviews, order!);
      if (existing != null) {
        review = existing;
        status = RateStatus.reviewed;
        return false;
      }
      final r = buildReview();
      await reviews.create(r);
      review = r;
      status = RateStatus.thanks;
      try {
        await marker.markRated(order!, uid!);
      } catch (_) {
        // The review is saved; the status change is the server's in production.
      }
      return true;
    } catch (_) {
      submitFailed = true;
      return false;
    } finally {
      submitting = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
