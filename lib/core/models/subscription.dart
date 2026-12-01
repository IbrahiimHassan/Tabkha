import 'codec.dart';

/// `subscriptions` collection (owner: Islam). Doc id == vendorId.
/// status: 'simulated' (cook toggled) | 'active' (admin/Function).
class Subscription {
  final String vendorId;
  final String plan; // 'free' | 'premium'
  final String status;
  final DateTime? renewsAt;

  const Subscription({required this.vendorId, this.plan = 'free', this.status = 'active', this.renewsAt});

  Map<String, dynamic> toMap() =>
      {'vendorId': vendorId, 'plan': plan, 'status': status, 'renewsAt': writeDate(renewsAt)};

  factory Subscription.fromMap(Map<String, dynamic> m) => Subscription(
        vendorId: m['vendorId'] as String,
        plan: (m['plan'] ?? 'free') as String,
        status: (m['status'] ?? 'active') as String,
        renewsAt: readDate(m['renewsAt']),
      );
}
