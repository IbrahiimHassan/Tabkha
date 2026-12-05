import 'codec.dart';

/// `reviews` collection (owner: Aly). One review per delivered order.
class Review {
  final String id;
  final String orderId;
  final String customerId;
  final String vendorId;
  final int rating; // 1..5
  final String comment;
  final DateTime createdAt;

  /// Reviewer's first name, copied when the review is written (AL-8).
  /// Null on older reviews: show a generic label instead.
  final String? customerName;

  const Review({
    required this.id,
    required this.orderId,
    required this.customerId,
    required this.vendorId,
    required this.rating,
    this.comment = '',
    required this.createdAt,
    this.customerName,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'orderId': orderId,
        'customerId': customerId,
        'vendorId': vendorId,
        'rating': rating,
        'comment': comment,
        'createdAt': writeDate(createdAt),
        'customerName': customerName,
      };

  factory Review.fromMap(Map<String, dynamic> m) => Review(
        id: (m['id'] ?? m['orderId']) as String,
        orderId: m['orderId'] as String,
        customerId: m['customerId'] as String,
        vendorId: m['vendorId'] as String,
        rating: readInt(m['rating']),
        comment: (m['comment'] ?? '') as String,
        createdAt: readDate(m['createdAt']) ?? DateTime.now(),
        customerName: m['customerName'] as String?,
      );
}
