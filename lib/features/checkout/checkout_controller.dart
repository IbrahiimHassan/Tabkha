import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/models/checkout.dart';
import '../../core/models/enums.dart';
import '../../core/models/order.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_state.dart';
import 'checkout_repository.dart';

enum CheckoutError { addressRequired, unavailable, paymentDeclined, saveFailed }

class CheckoutController extends ChangeNotifier {
  CheckoutController({
    required this.cart,
    required this.repository,
    this.previewDelay = const Duration(milliseconds: 1100),
  }) {
    cart.addListener(_cartChanged);
    _cartChanged();
  }

  final CartController cart;
  final CheckoutRepository repository;
  final Duration previewDelay;
  CheckoutDraft _draft = const CheckoutDraft();
  String? _customerId;
  String? _vendorId;
  String? _attemptId;
  CartState? _lastCart;
  bool _disposed = false;
  bool isSubmitting = false;
  CheckoutError? error;
  CheckoutReceipt? receipt;

  CheckoutDraft get draft => _draft;
  bool get isPreview => repository.isPreview;
  bool get isAvailable => repository.isAvailable;
  CheckoutQuote get quote => CheckoutQuote(
    subtotalCents: cart.state.subtotalCents,
    discountCents: cart.state.discountCents,
    deliveryFeeCents: _draft.deliveryMethod == DeliveryMethod.delivery
        ? 1500
        : 0,
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _cartChanged() {
    if (!identical(_lastCart, cart.state)) {
      _lastCart = cart.state;
      _attemptId = null;
    }
    if (_customerId != cart.customerId || _vendorId != cart.state.vendor?.uid) {
      final accountChanged = _customerId != cart.customerId;
      _customerId = cart.customerId;
      _vendorId = cart.state.vendor?.uid;
      _attemptId = null;
      error = null;
      if (accountChanged) {
        receipt = null;
        _draft = CheckoutDraft(
          address: isPreview
              ? const CheckoutAddress(
                  street: 'Nasr City, Street 9, Building 12',
                  details: 'Floor 3, Apt 6 · Ring bell',
                )
              : null,
        );
      }
    }
    _notify();
  }

  void update({
    DeliveryMethod? deliveryMethod,
    CheckoutPaymentMethod? paymentMethod,
    CheckoutAddress? address,
    DateTime? scheduledFor,
    bool asSoonAsPossible = false,
  }) {
    if (isSubmitting) return;
    _draft = CheckoutDraft(
      deliveryMethod: deliveryMethod ?? _draft.deliveryMethod,
      paymentMethod: paymentMethod ?? _draft.paymentMethod,
      address: address ?? _draft.address,
      scheduledFor: asSoonAsPossible
          ? null
          : scheduledFor ?? _draft.scheduledFor,
    );
    error = null;
    _attemptId = null;
    _notify();
  }

  bool validate() {
    error = null;
    if (!isAvailable ||
        cart.isLoading ||
        cart.state.isEmpty ||
        cart.customerId == null) {
      error = CheckoutError.unavailable;
    } else if (_draft.deliveryMethod == DeliveryMethod.delivery &&
        (_draft.address == null || _draft.address!.street.trim().isEmpty)) {
      error = CheckoutError.addressRequired;
    }
    _notify();
    return error == null;
  }

  Future<CheckoutReceipt?> submit({bool declinePreviewPayment = false}) async {
    if (isSubmitting || !validate()) return null;
    final customerId = cart.customerId!;
    final snapshot = cart.state;
    final submittedDraft = _draft;
    final submittedQuote = quote;
    _attemptId ??=
        'TK-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
        '${Random().nextInt(65536).toRadixString(36)}';
    final attemptId = _attemptId!;
    isSubmitting = true;
    _notify();
    try {
      await Future<void>.delayed(previewDelay);
      if (_disposed ||
          customerId != cart.customerId ||
          !identical(snapshot, cart.state)) {
        return null;
      }
      if (submittedDraft.paymentMethod == CheckoutPaymentMethod.card &&
          declinePreviewPayment) {
        error = CheckoutError.paymentDeclined;
        return null;
      }
      final now = DateTime.now();
      final result = await repository.placeOrder(
        CheckoutReceipt(
          order: Order(
            id: attemptId,
            customerId: customerId,
            vendorId: snapshot.vendor!.uid,
            items: [
              for (final item in snapshot.items)
                OrderItem(
                  dishId: item.dish.id,
                  name: item.dish.titleEn,
                  price: item.unitPriceCents / 100,
                  quantity: item.quantity,
                ),
            ],
            subtotal: submittedQuote.subtotalCents / 100,
            commission: submittedQuote.commissionCents / 100,
            total: submittedQuote.totalCents / 100,
            promoCode: snapshot.promoCode,
            paymentMethod: submittedDraft.paymentMethod.name,
            deliveryType: submittedDraft.deliveryMethod.name,
            status: OrderStatus.placed,
            statusHistory: [
              StatusEntry(status: OrderStatus.placed, at: now, by: customerId),
            ],
            createdAt: now,
            updatedAt: now,
          ),
          kitchenName: snapshot.vendor!.kitchenName,
          draft: submittedDraft,
          quote: submittedQuote,
          paymentReference:
              submittedDraft.paymentMethod == CheckoutPaymentMethod.card
              ? 'preview-$attemptId'
              : null,
        ),
      );
      if (_disposed || customerId != cart.customerId) return null;
      receipt = result;
      if (identical(snapshot, cart.state)) await cart.clear();
      return result;
    } catch (_) {
      if (!_disposed && customerId == cart.customerId) {
        error = CheckoutError.saveFailed;
      }
      return null;
    } finally {
      isSubmitting = false;
      _notify();
    }
  }

  Future<CheckoutReceipt?> getReceipt(String id) async {
    final result = receipt?.order.id == id
        ? receipt
        : await repository.getReceipt(id);
    return result?.order.customerId == cart.customerId ? result : null;
  }

  @override
  void dispose() {
    _disposed = true;
    cart.removeListener(_cartChanged);
    super.dispose();
  }
}
