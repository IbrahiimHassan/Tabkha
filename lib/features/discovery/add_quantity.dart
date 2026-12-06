import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../cart/cart_controller.dart';
import '../cart/screens/cart_screen.dart' show addDishToCart;

/// Adds [count] of [dish] through Islam's cart without changing it:
/// `addDishToCart` adds one (and asks before replacing another cook's cart),
/// then `setQuantity` tops it up. Quantities already in the cart are kept, and
/// the total is capped at the cart's limit of 99.
Future<AddToCartResult> addQuantityToCart(
  BuildContext context,
  Dish dish,
  Vendor vendor,
  int count,
) async {
  final cart = context.read<CartController>();
  final result = await addDishToCart(context, dish, vendor);
  if (result != AddToCartResult.added || count <= 1) return result;
  final item = cart.state.items.where((i) => i.dish.id == dish.id).firstOrNull;
  if (item == null) return AddToCartResult.unavailable;
  final target = item.quantity + count - 1;
  if (target > _cartLimit) {
    await cart.setQuantity(dish.id, _cartLimit);
    return AddToCartResult.limitReached;
  }
  await cart.setQuantity(dish.id, target);
  return AddToCartResult.added;
}

/// CartController accepts 0..99 per dish.
const _cartLimit = 99;
