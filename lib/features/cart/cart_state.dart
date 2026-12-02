import '../../core/models/dish.dart';
import '../../core/models/vendor.dart';

class CartItem {
  const CartItem({required this.dish, required this.quantity});

  final Dish dish;
  final int quantity;
  int get unitPriceCents => (dish.price * 100).round();
  int get totalCents => unitPriceCents * quantity;

  Map<String, dynamic> toMap() => {'dish': dish.toMap(), 'quantity': quantity};

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final quantity = map['quantity'] as int;
    final dish = Dish.fromMap(Map<String, dynamic>.from(map['dish'] as Map));
    if (quantity < 1 ||
        quantity > 99 ||
        !dish.price.isFinite ||
        dish.price < 0) {
      throw const FormatException('Invalid cart item');
    }
    return CartItem(dish: dish, quantity: quantity);
  }
}

/// Local snapshots only. Checkout must revalidate prices, availability and promos.
class CartState {
  const CartState({
    this.vendor,
    this.items = const [],
    this.promoCode,
    this.promoPercent = 0,
  });

  final Vendor? vendor;
  final List<CartItem> items;
  final String? promoCode;
  final int promoPercent;

  bool get isEmpty => items.isEmpty;
  int get quantity => items.fold(0, (sum, item) => sum + item.quantity);
  int get subtotalCents => items.fold(0, (sum, item) => sum + item.totalCents);
  int get discountCents => (subtotalCents * promoPercent / 100).round();
  int get totalCents => subtotalCents - discountCents;

  Map<String, dynamic> toMap() => {
    'vendor': vendor?.toMap(),
    'items': items.map((item) => item.toMap()).toList(),
    'promoCode': promoCode,
    'promoPercent': promoPercent,
  };

  factory CartState.fromMap(Map<String, dynamic> map) {
    final items = (map['items'] as List)
        .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item as Map)))
        .toList();
    if (items.isEmpty) return const CartState();
    final vendor = Vendor.fromMap(
      Map<String, dynamic>.from(map['vendor'] as Map),
    );
    final percent = (map['promoPercent'] ?? 0) as int;
    if (items.any((item) => item.dish.vendorId != vendor.uid) ||
        items.map((item) => item.dish.id).toSet().length != items.length ||
        percent < 0 ||
        percent > 100) {
      throw const FormatException('Invalid cart');
    }
    return CartState(
      vendor: vendor,
      items: List.unmodifiable(items),
      promoCode: map['promoCode'] as String?,
      promoPercent: percent,
    );
  }
}
