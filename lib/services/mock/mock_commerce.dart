import '../../core/dishes/dish_repository.dart';
import '../../core/orders/local_order_repository.dart';
import '../../core/promo_codes/promo_code_repository.dart';
import '../../core/seed_data.dart';
import '../../core/vendors/vendor_repository.dart';
import '../../features/cart/cart_state.dart';
import '../../features/cart/cart_storage.dart';
import 'mock_checkout_repository.dart';

/// Shared local commerce dependencies for MOCK builds. Never uses Firebase.
class MockCommerce {
  MockCommerce({
    required this.orders,
    required this.vendors,
    required this.dishes,
    required this.promos,
  });
  final LocalOrderRepository orders;
  final VendorRepository vendors;
  final DishRepository dishes;
  final PromoCodeRepository promos;
  late final MockCheckoutRepository checkout = MockCheckoutRepository(
    orders: orders,
    vendors: vendors,
    dishes: dishes,
    promos: promos,
  );
  late final CartState initialCart;

  Future<void> initialize({
    CartStorage? carts,
    Iterable<String> customerIds = const [],
  }) async {
    final vendor = (await vendors.get(SeedData.verifiedCookId))!;
    // Keep the development menu usable after the original 17:00 seed cutoff.
    final demoVendor = vendor.copyWith(
      cutoffTime: '23:59',
      dailyCapacity: 1000000,
    );
    await vendors.update(demoVendor);
    initialCart = CartState(
      vendor: demoVendor,
      items: [
        CartItem(dish: (await dishes.get('dish_1'))!, quantity: 1),
        CartItem(dish: (await dishes.get('dish_3'))!, quantity: 2),
      ],
    );
    for (final order in SeedData.orders) {
      if (await orders.get(order.id) == null) await orders.create(order);
    }
    // Older mock builds loaded the Firebase fixture into the mock cart box.
    if (carts != null) {
      for (final id in customerIds) {
        final saved = await carts.read(id);
        if ((saved?['vendor'] as Map?)?['uid'] == 'stitch_om_ahmed') {
          await carts.write(id, initialCart.toMap());
        }
      }
    }
  }

  /// Explicitly reset only the three sample fixtures; keep user-created orders.
  Future<void> reloadSamples() async {
    for (final order in SeedData.orders) {
      await orders.create(order);
    }
  }
}
