import 'package:flutter/foundation.dart';

import '../../core/models/dish.dart';
import '../../core/models/enums.dart';
import '../../core/models/vendor.dart';
import '../../core/promo_codes/promo_code_repository.dart';
import 'cart_state.dart';
import 'cart_storage.dart';

enum AddToCartResult { added, differentCook, unavailable, limitReached }

enum ApplyPromoResult { applied, invalid, unavailable }

class CartController extends ChangeNotifier {
  CartController({required this.storage, this.promos, this.initialCart});

  final CartStorage storage;
  final PromoCodeRepository? promos;
  final CartState? initialCart;
  CartState _state = const CartState();
  String? _customerId;
  Future<void> _writes = Future.value();
  int _revision = 0;
  bool _disposed = false;
  bool _restoreFailed = false;
  bool isLoading = false;
  bool hasStorageError = false;

  CartState get state => _state;
  String? get customerId => _customerId;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> setCustomer(String? customerId, {bool force = false}) async {
    if (_customerId == customerId && !force) return;
    _customerId = customerId;
    final revision = ++_revision;
    _state = const CartState();
    hasStorageError = false;
    _restoreFailed = false;
    isLoading = customerId != null;
    _notify();
    if (customerId == null) return;
    try {
      await _writes;
      final saved = await storage.read(customerId);
      if (_disposed || revision != _revision) return;
      _state = saved == null
          ? initialCart ?? const CartState()
          : CartState.fromMap(saved);
      // A saved promo is an estimate, never proof of redemption eligibility.
      if (_state.promoCode != null && promos == null) {
        _state = CartState(vendor: _state.vendor, items: _state.items);
      }
      if (saved == null && !_state.isEmpty) await _persist();
    } catch (_) {
      if (revision == _revision) {
        hasStorageError = true;
        _restoreFailed = true;
      }
    } finally {
      if (revision == _revision) {
        isLoading = false;
        _notify();
      }
    }
  }

  Future<AddToCartResult> addDish(
    Dish dish,
    Vendor vendor, {
    bool replace = false,
  }) async {
    if (_customerId == null ||
        isLoading ||
        _restoreFailed ||
        !dish.isAvailable ||
        !dish.vendorVerified ||
        !vendor.isVerified ||
        vendor.verificationStatus != VerificationStatus.verified ||
        dish.vendorId != vendor.uid ||
        !dish.price.isFinite ||
        dish.price < 0) {
      return AddToCartResult.unavailable;
    }
    if (!_state.isEmpty && _state.vendor!.uid != vendor.uid && !replace) {
      return AddToCartResult.differentCook;
    }
    final items = replace ? <CartItem>[] : [..._state.items];
    final index = items.indexWhere((item) => item.dish.id == dish.id);
    if (index < 0) {
      items.add(CartItem(dish: dish, quantity: 1));
    } else {
      if (items[index].quantity == 99) return AddToCartResult.limitReached;
      items[index] = CartItem(dish: dish, quantity: items[index].quantity + 1);
    }
    _state = CartState(
      vendor: vendor,
      items: List.unmodifiable(items),
      promoCode: replace ? null : _state.promoCode,
      promoPercent: replace ? 0 : _state.promoPercent,
    );
    await _persist();
    return AddToCartResult.added;
  }

  Future<void> setQuantity(String dishId, int quantity) async {
    if (quantity < 0 || quantity > 99 || isLoading) return;
    final items = <CartItem>[
      for (final item in _state.items)
        if (item.dish.id != dishId)
          item
        else if (quantity > 0)
          CartItem(dish: item.dish, quantity: quantity),
    ];
    _state = items.isEmpty
        ? const CartState()
        : CartState(
            vendor: _state.vendor,
            items: List.unmodifiable(items),
            promoCode: _state.promoCode,
            promoPercent: _state.promoPercent,
          );
    await _persist();
  }

  Future<ApplyPromoResult> applyPromo(String code) async {
    if (promos == null || _state.isEmpty) return ApplyPromoResult.unavailable;
    final customerId = _customerId;
    final vendorId = _state.vendor!.uid;
    try {
      final promo = await promos!.get(code.trim().toUpperCase());
      if (_disposed ||
          customerId != _customerId ||
          vendorId != _state.vendor?.uid) {
        return ApplyPromoResult.unavailable;
      }
      if (promo == null ||
          !promo.active ||
          promo.usedCount >= promo.maxUses ||
          promo.percent < 1 ||
          promo.percent > 100) {
        return ApplyPromoResult.invalid;
      }
      _state = CartState(
        vendor: _state.vendor,
        items: _state.items,
        promoCode: promo.code,
        promoPercent: promo.percent,
      );
      await _persist();
      return ApplyPromoResult.applied;
    } catch (_) {
      return ApplyPromoResult.unavailable;
    }
  }

  Future<void> removePromo() async {
    _state = CartState(vendor: _state.vendor, items: _state.items);
    await _persist();
  }

  Future<void> clear() async {
    _state = const CartState();
    await _persist();
  }

  Future<void> loadTestCart() async {
    if (initialCart == null ||
        _customerId == null ||
        isLoading ||
        _restoreFailed) {
      return;
    }
    _state = CartState(vendor: initialCart!.vendor, items: initialCart!.items);
    await _persist();
  }

  Future<void> retrySave() =>
      _restoreFailed ? setCustomer(_customerId, force: true) : _persist();

  Future<void> _persist() async {
    final customerId = _customerId;
    if (customerId == null) return;
    final snapshot = _state.toMap();
    _notify();
    // Preserve write order and capture the customer before an account switch.
    final write = _writes.then((_) => storage.write(customerId, snapshot));
    _writes = write.catchError((Object _) {});
    try {
      await write;
      if (_customerId == customerId) hasStorageError = false;
    } catch (_) {
      if (_customerId == customerId) hasStorageError = true;
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
