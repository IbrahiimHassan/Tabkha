import 'codec.dart';
import 'enums.dart';

/// Snapshot of a dish at order time (name, price, quantity).
class OrderItem {
  final String dishId;
  final String name;
  final double price;
  final int quantity;
  const OrderItem({required this.dishId, required this.name, required this.price, required this.quantity});

  Map<String, dynamic> toMap() => {'dishId': dishId, 'name': name, 'price': price, 'quantity': quantity};
  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        dishId: (m['dishId'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        price: readDouble(m['price']),
        quantity: readInt(m['quantity'], 1),
      );
}

class StatusEntry {
  final OrderStatus status;
  final DateTime at;
  final String? by;
  const StatusEntry({required this.status, required this.at, this.by});

  Map<String, dynamic> toMap() => {'status': status.value, 'at': writeDate(at), 'by': by};
  factory StatusEntry.fromMap(Map<String, dynamic> m) => StatusEntry(
        status: OrderStatus.fromValue(m['status'] as String),
        at: readDate(m['at']) ?? DateTime.now(),
        by: m['by'] as String?,
      );
}

/// `orders` collection (owner: Islam).
class Order {
  final String id;
  final String customerId;
  final String vendorId;
  final List<OrderItem> items;
  final double subtotal;
  final double commission;
  final double total;
  final String? promoCode;
  final String paymentMethod; // 'cash' | 'card'
  final String deliveryType; // 'pickup' | 'delivery'
  final OrderStatus status;
  final List<StatusEntry> statusHistory;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Order({
    required this.id,
    required this.customerId,
    required this.vendorId,
    required this.items,
    required this.subtotal,
    required this.commission,
    required this.total,
    this.promoCode,
    this.paymentMethod = 'cash',
    this.deliveryType = 'pickup',
    required this.status,
    this.statusHistory = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  Order copyWith({OrderStatus? status, List<StatusEntry>? statusHistory, DateTime? updatedAt}) => Order(
        id: id,
        customerId: customerId,
        vendorId: vendorId,
        items: items,
        subtotal: subtotal,
        commission: commission,
        total: total,
        promoCode: promoCode,
        paymentMethod: paymentMethod,
        deliveryType: deliveryType,
        status: status ?? this.status,
        statusHistory: statusHistory ?? this.statusHistory,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'customerId': customerId,
        'vendorId': vendorId,
        'items': items.map((e) => e.toMap()).toList(),
        'subtotal': subtotal,
        'commission': commission,
        'total': total,
        'promoCode': promoCode,
        'paymentMethod': paymentMethod,
        'deliveryType': deliveryType,
        'status': status.value,
        'statusHistory': statusHistory.map((e) => e.toMap()).toList(),
        'createdAt': writeDate(createdAt),
        'updatedAt': writeDate(updatedAt),
      };

  factory Order.fromMap(Map<String, dynamic> m) => Order(
        id: m['id'] as String,
        customerId: m['customerId'] as String,
        vendorId: m['vendorId'] as String,
        items: ((m['items'] as List?) ?? [])
            .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        subtotal: readDouble(m['subtotal']),
        commission: readDouble(m['commission']),
        total: readDouble(m['total']),
        promoCode: m['promoCode'] as String?,
        paymentMethod: (m['paymentMethod'] ?? 'cash') as String,
        deliveryType: (m['deliveryType'] ?? 'pickup') as String,
        status: OrderStatus.fromValue(m['status'] as String),
        statusHistory: ((m['statusHistory'] as List?) ?? [])
            .map((e) => StatusEntry.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        createdAt: readDate(m['createdAt']) ?? DateTime.now(),
        updatedAt: readDate(m['updatedAt']) ?? DateTime.now(),
      );
}
