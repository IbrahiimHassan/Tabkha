import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_state.dart';

class PreparedReorder {
  const PreparedReorder(this.vendor, this.items);
  final Vendor vendor;
  final List<(Dish, int)> items;
}

/// Resolve every current dish before touching the cart. Historical prices are
/// references only; reordering always uses the current menu price.
Future<PreparedReorder?> prepareReorder(
  Order order,
  DishRepository dishes,
  VendorRepository vendors,
) async {
  final vendor = await vendors.get(order.vendorId);
  if (vendor == null ||
      !vendor.isVerified ||
      vendor.verificationStatus != VerificationStatus.verified ||
      order.items.isEmpty) {
    return null;
  }
  final quantities = <String, int>{};
  for (final item in order.items) {
    quantities.update(
      item.dishId,
      (quantity) => quantity + item.quantity,
      ifAbsent: () => item.quantity,
    );
  }
  final result = <(Dish, int)>[];
  for (final item in quantities.entries) {
    if (item.value < 1 || item.value > 99) return null;
    final dish = await dishes.get(item.key);
    if (dish == null ||
        dish.vendorId != vendor.uid ||
        !dish.vendorVerified ||
        !dish.isAvailable ||
        !dish.price.isFinite ||
        dish.price < 0) {
      return null;
    }
    result.add((dish, item.value));
  }
  return PreparedReorder(vendor, List.unmodifiable(result));
}

enum ReorderResult { added, changed, unavailable, saveFailed }

Future<ReorderResult> applyReorder(
  PreparedReorder prepared,
  CartController cart,
  String customerId,
  CartState expectedCart,
) async {
  if (cart.customerId != customerId || !identical(cart.state, expectedCart)) {
    return ReorderResult.changed;
  }
  if (cart.isLoading || prepared.items.isEmpty) {
    return ReorderResult.unavailable;
  }
  for (var index = 0; index < prepared.items.length; index++) {
    if (cart.customerId != customerId) return ReorderResult.changed;
    final (dish, quantity) = prepared.items[index];
    final result = await cart.addDish(
      dish,
      prepared.vendor,
      replace: index == 0,
    );
    if (result != AddToCartResult.added) return ReorderResult.unavailable;
    if (cart.customerId != customerId) return ReorderResult.changed;
    if (quantity > 1) await cart.setQuantity(dish.id, quantity);
    if (cart.hasStorageError) return ReorderResult.saveFailed;
  }
  return cart.customerId == customerId
      ? ReorderResult.added
      : ReorderResult.changed;
}
