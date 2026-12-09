import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/dishes/mock_dish_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/core/vendors/mock_vendor_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_storage.dart';
import 'package:tabkha/features/orders/order_reorder.dart';

import '../../support/tracking_test_orders.dart';

void main() {
  test(
    'reorder validates every current dish and uses current prices',
    () async {
      final dishes = MockDishRepository();
      final vendors = MockVendorRepository();
      final dish = (await dishes.get('dish_1'))!;
      await dishes.update(dish.copyWith(price: 105));
      final prepared = await prepareReorder(trackingOrder(), dishes, vendors);
      expect(prepared!.items.single.$1.price, 105);
      expect(prepared.items.single.$2, 2);
      final cart = CartController(storage: MemoryCartStorage());
      addTearDown(cart.dispose);
      await cart.setCustomer(SeedData.customer1Id);
      expect(
        await applyReorder(prepared, cart, SeedData.customer1Id, cart.state),
        ReorderResult.added,
      );
      expect(cart.state.subtotalCents, 21000);
      expect(cart.state.items.single.quantity, 2);
      await dishes.update(dish.copyWith(isAvailable: false));
      final before = cart.state;
      expect(await prepareReorder(trackingOrder(), dishes, vendors), isNull);
      expect(identical(cart.state, before), true);
    },
  );

  test(
    'account or cart changes during preparation never overwrite the new cart',
    () async {
      final dishes = MockDishRepository();
      final vendors = MockVendorRepository();
      final cart = CartController(storage: MemoryCartStorage());
      addTearDown(cart.dispose);
      await cart.setCustomer(SeedData.customer1Id);
      final before = cart.state;
      final prepared = (await prepareReorder(
        trackingOrder(),
        dishes,
        vendors,
      ))!;
      await cart.addDish((await dishes.get('dish_3'))!, prepared.vendor);
      expect(
        await applyReorder(prepared, cart, SeedData.customer1Id, before),
        ReorderResult.changed,
      );
      expect(cart.state.items.single.dish.id, 'dish_3');
      await cart.setCustomer(SeedData.customer2Id);
      expect(
        await applyReorder(prepared, cart, SeedData.customer1Id, cart.state),
        ReorderResult.changed,
      );
      expect(cart.state.isEmpty, true);
    },
  );
}
