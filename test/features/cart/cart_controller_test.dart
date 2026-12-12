import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/features/cart/cart_controller.dart';
import 'package:tabkha/features/cart/cart_demo_data.dart';
import 'package:tabkha/features/cart/cart_storage.dart';

void main() {
  CartController controller(CartStorage storage) => CartController(
    storage: storage,
    promos: MockPromoCodeRepository(),
    initialCart: demoCart,
  );

  test('quantities, discounts and removals recalculate in cents', () async {
    final cart = controller(MemoryCartStorage());
    addTearDown(cart.dispose);
    await cart.setCustomer('cust_1');
    expect(cart.state.subtotalCents, 25500);
    expect(cart.state.discountCents, 2550);
    expect(cart.state.totalCents, 22950);
    await cart.setQuantity('stitch_zucchini', 2);
    expect(cart.state.totalCents, 31500);
    await cart.removePromo();
    expect(cart.state.totalCents, 35000);
    expect(await cart.applyPromo('  welcome10 '), ApplyPromoResult.applied);
    expect(cart.state.totalCents, 31500);
    expect(await cart.applyPromo('wrong'), ApplyPromoResult.invalid);
    expect(cart.state.promoCode, 'WELCOME10');
    await cart.setQuantity('stitch_rice_pudding', 0);
    expect(cart.state.totalCents, 17100);
    await cart.setQuantity('stitch_zucchini', 0);
    expect(cart.state.isEmpty, isTrue);
    expect(cart.state.vendor, isNull);
    expect(cart.state.promoCode, isNull);
  });

  test(
    'a different cook cannot replace items without explicit confirmation',
    () async {
      final cart = controller(MemoryCartStorage());
      addTearDown(cart.dispose);
      await cart.setCustomer('cust_1');
      final other = Vendor(
        uid: 'other',
        kitchenName: 'Other kitchen',
        bio: '',
        address: '',
        geo: demoCart.vendor!.geo,
        isVerified: true,
        verificationStatus: VerificationStatus.verified,
      );
      const dish = Dish(
        id: 'other_dish',
        vendorId: 'other',
        vendorVerified: true,
        titleAr: 'طبق',
        titleEn: 'Other dish',
        price: 10,
      );
      expect(await cart.addDish(dish, other), AddToCartResult.differentCook);
      expect(cart.state.vendor!.uid, demoCart.vendor!.uid);
      expect(cart.state.items.length, 2);
      expect(
        await cart.addDish(dish, other, replace: true),
        AddToCartResult.added,
      );
      expect(cart.state.vendor!.uid, 'other');
      expect(cart.state.items.single.dish.id, 'other_dish');
      expect(cart.state.promoCode, isNull);
      expect(
        await cart.addDish(dish.copyWith(isAvailable: false), other),
        AddToCartResult.unavailable,
      );
      expect(
        await cart.addDish(dish, other.copyWith(isVerified: false)),
        AddToCartResult.unavailable,
      );
    },
  );

  test(
    'customer carts are isolated and clearing stays cleared on restart',
    () async {
      final storage = MemoryCartStorage();
      final cart = controller(storage);
      addTearDown(cart.dispose);
      await cart.setCustomer('cust_1');
      await cart.setQuantity('stitch_zucchini', 3);
      await cart.setCustomer(null);
      expect(cart.state.isEmpty, isTrue);
      await cart.setCustomer('cust_2');
      expect(cart.state.items.first.quantity, 1);
      await cart.setCustomer('cust_1');
      expect(cart.state.items.first.quantity, 3);
      await cart.setQuantity('stitch_zucchini', 0);
      await cart.setQuantity('stitch_rice_pudding', 0);
      final restarted = controller(storage);
      addTearDown(restarted.dispose);
      await restarted.setCustomer('cust_1');
      expect(restarted.state.isEmpty, isTrue);
    },
  );

  test(
    'loading the test cart restores matching dishes without a sample promo',
    () async {
      final storage = MemoryCartStorage();
      final cart = CartController(storage: storage, initialCart: demoCart);
      addTearDown(cart.dispose);
      await cart.setCustomer('firebase-customer');
      await cart.clear();
      await cart.loadTestCart();
      expect(cart.state.vendor!.uid, 'stitch_om_ahmed');
      expect(
        cart.state.items.every(
          (i) => i.dish.vendorId == cart.state.vendor!.uid,
        ),
        isTrue,
      );
      expect(cart.state.items.map((i) => i.quantity), [1, 2]);
      expect(cart.state.promoCode, isNull);
      expect(cart.state.totalCents, 25500);
      final restored = CartController(storage: storage);
      addTearDown(restored.dispose);
      await restored.setCustomer('firebase-customer');
      expect(restored.state.totalCents, 25500);
    },
  );

  test(
    'Hive restores a cart after its box has been closed and reopened',
    () async {
      final directory = await Directory.systemTemp.createTemp('tabkha-cart-');
      addTearDown(() async {
        await Hive.close();
        await directory.delete(recursive: true);
      });
      Hive.init(directory.path);
      final firstBox = await Hive.openBox<dynamic>('cart');
      final first = controller(HiveCartStorage(firstBox));
      await first.setCustomer('cust_1');
      await first.setQuantity('stitch_rice_pudding', 3);
      first.dispose();
      await firstBox.close();
      final reopened = await Hive.openBox<dynamic>('cart');
      final restored = controller(HiveCartStorage(reopened));
      addTearDown(restored.dispose);
      await restored.setCustomer('cust_1');
      expect(restored.state.items.last.quantity, 3);
      expect(restored.state.totalCents, 30150);
    },
  );

  test(
    'retrying a failed read restores the existing cart without overwriting it',
    () async {
      final storage = _FailingReadStorage();
      final cart = controller(storage);
      addTearDown(cart.dispose);
      await cart.setCustomer('cust_1');
      expect(cart.hasStorageError, isTrue);
      expect(storage.writes, 0);
      storage.fail = false;
      await cart.retrySave();
      expect(cart.hasStorageError, isFalse);
      expect(cart.state.totalCents, 22950);
      expect(storage.writes, 0);
    },
  );
}

class _FailingReadStorage implements CartStorage {
  bool fail = true;
  int writes = 0;

  @override
  Future<Map<String, dynamic>?> read(String customerId) async {
    if (fail) throw const FileSystemException('Unavailable');
    return demoCart.toMap();
  }

  @override
  Future<void> write(String customerId, Map<String, dynamic> value) async {
    writes++;
  }
}
