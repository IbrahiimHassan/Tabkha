import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../core/models/checkout.dart';
import '../../core/models/enums.dart';
import '../../core/models/order.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_state.dart';
import 'checkout_repository.dart';
import 'card_payment.dart';

enum CheckoutError {
  addressRequired,
  unavailable,
  paymentDeclined,
  saveFailed,
  cardUnavailable,
  paymentPending,
  paymentReview,
}

class CheckoutController extends ChangeNotifier {
  CheckoutController({required this.cart, required this.repository}) {
    cart.addListener(_cartChanged);
    _cartChanged();
  }

  final CartController cart;
  final CheckoutRepository repository;
  CheckoutDraft _draft = const CheckoutDraft();
  String? _customerId;
  String? _vendorId;
  String? _attemptId;
  CartState? _lastCart;
  bool _disposed = false;
  bool isSubmitting = false;
  bool isPreparingCard = false;
  CardPaymentSession? cardSession;
  CheckoutReceipt? _pendingCardRequest;
  CartState? _pendingCardCart;
  bool get cardConfirmationPending => _pendingCardRequest != null;
  bool get isBusy => isSubmitting || isPreparingCard;
  CheckoutQuote get paymentQuote => _pendingCardRequest?.quote ?? quote;
  CheckoutError? error;
  String? backendError;
  CheckoutReceipt? receipt;

  CheckoutDraft get draft => _draft;
  bool get isAvailable => repository.isAvailable;
  bool get isSimulated => repository is SimulatedCheckout;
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
      if (!cardConfirmationPending) _attemptId = null;
      cardSession = null;
    }
    if (_customerId != cart.customerId || _vendorId != cart.state.vendor?.uid) {
      final accountChanged = _customerId != cart.customerId;
      _customerId = cart.customerId;
      _vendorId = cart.state.vendor?.uid;
      _attemptId = null;
      error = null;
      backendError = null;
      if (accountChanged) {
        receipt = null;
        cardSession = null;
        _pendingCardRequest = null;
        _pendingCardCart = null;
        _draft = const CheckoutDraft();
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
    if (isBusy || cardConfirmationPending) return;
    // A card order is collected by the customer, so paying by card means
    // pickup, and choosing delivery means paying cash at the door. Cash with
    // pickup stays possible. Whichever the customer changes, the other follows
    // only when it has to.
    if (paymentMethod == CheckoutPaymentMethod.card && deliveryMethod == null) {
      deliveryMethod = DeliveryMethod.pickup;
    } else if (deliveryMethod == DeliveryMethod.delivery &&
        paymentMethod == null) {
      paymentMethod = CheckoutPaymentMethod.cash;
    }
    _draft = CheckoutDraft(
      deliveryMethod: deliveryMethod ?? _draft.deliveryMethod,
      paymentMethod: paymentMethod ?? _draft.paymentMethod,
      address: address ?? _draft.address,
      scheduledFor: asSoonAsPossible
          ? null
          : scheduledFor ?? _draft.scheduledFor,
    );
    error = null;
    cardSession = null;
    _attemptId = null;
    backendError = null;
    _notify();
  }

  bool validate() {
    error = null;
    backendError = null;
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

  CheckoutReceipt _request() {
    _attemptId ??=
        'TK-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
        '${Random().nextInt(65536).toRadixString(36)}';
    final customerId = cart.customerId!;
    final snapshot = cart.state;
    final now = DateTime.now();
    final totals = quote;
    return CheckoutReceipt(
      order: Order(
        id: _attemptId!,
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
        subtotal: totals.subtotalCents / 100,
        commission: totals.commissionCents / 100,
        total: totals.totalCents / 100,
        promoCode: snapshot.promoCode,
        paymentMethod: _draft.paymentMethod.name,
        deliveryType: _draft.deliveryMethod.name,
        status: OrderStatus.placed,
        statusHistory: [
          StatusEntry(status: OrderStatus.placed, at: now, by: customerId),
        ],
        createdAt: now,
        updatedAt: now,
      ),
      kitchenName: snapshot.vendor!.kitchenName,
      draft: _draft,
      quote: totals,
    );
  }

  void _failure(Object failure) {
    error = switch (failure) {
      PaymentDeclinedException() => CheckoutError.paymentDeclined,
      PaymentConfirmationPending() => CheckoutError.paymentPending,
      CardPaymentUnavailable() => CheckoutError.cardUnavailable,
      PaymentReviewRequired() => CheckoutError.paymentReview,
      _ => CheckoutError.saveFailed,
    };
    backendError = failure is PaymentDeclinedException
        ? failure.message
        : failure is FirebaseFunctionsException
        ? failure.message
        : failure is StateError
        ? failure.message.toString()
        : null;
  }

  Future<void> prepareCardPayment() async {
    if (isBusy || (!cardConfirmationPending && !validate())) return;
    final repository = this.repository;
    if (repository is! CardCheckoutRepository) {
      error = CheckoutError.cardUnavailable;
      _notify();
      return;
    }
    final request = _pendingCardRequest ?? _request();
    final snapshot = cart.state;
    isPreparingCard = true;
    error = null;
    backendError = null;
    _notify();
    try {
      final session = await (repository as CardCheckoutRepository)
          .prepareCardPayment(request);
      if (_disposed ||
          request.order.customerId != cart.customerId ||
          (!cardConfirmationPending && !identical(snapshot, cart.state))) {
        return;
      }
      cardSession = session;
      if (session.confirmationPending) {
        _pendingCardRequest = request;
        _pendingCardCart ??= snapshot;
      }
    } catch (failure) {
      if (!_disposed && request.order.customerId == cart.customerId) {
        if (failure is PaymentReviewRequired) {
          _pendingCardRequest = request;
          _pendingCardCart = snapshot;
        }
        _failure(failure);
      }
    } finally {
      isPreparingCard = false;
      _notify();
    }
  }

  Future<CheckoutReceipt?> submit({
    CardPaymentDetails? card,
    CardAuthentication? authenticate,
  }) async {
    if (isBusy || (!cardConfirmationPending && !validate())) return null;
    final request = _pendingCardRequest ?? _request();
    final customerId = request.order.customerId;
    if (customerId != cart.customerId) return null;
    final snapshot = _pendingCardCart ?? cart.state;
    final repository = this.repository;
    isSubmitting = true;
    error = null;
    backendError = null;
    _notify();
    try {
      await Future<void>.value();
      if (_disposed ||
          customerId != cart.customerId ||
          (!cardConfirmationPending && !identical(snapshot, cart.state))) {
        return null;
      }
      final result =
          request.draft.paymentMethod == CheckoutPaymentMethod.card &&
              repository is CardCheckoutRepository
          ? await (repository as CardCheckoutRepository).placeCardOrder(
              request,
              card: card,
              authenticate: authenticate ?? (_) async {},
            )
          : await repository.placeOrder(request);
      if (_disposed || customerId != cart.customerId) return null;
      receipt = result;
      _pendingCardRequest = null;
      _pendingCardCart = null;
      cardSession = null;
      if (identical(snapshot, cart.state)) await cart.clear();
      return result;
    } catch (failure) {
      if (!_disposed && customerId == cart.customerId) {
        if ((failure is PaymentConfirmationPending ||
                failure is PaymentReviewRequired) &&
            request.draft.paymentMethod == CheckoutPaymentMethod.card) {
          _pendingCardRequest = request;
          _pendingCardCart = snapshot;
        } else if (failure is PaymentDeclinedException ||
            failure is CardPaymentUnavailable) {
          _pendingCardRequest = null;
          _pendingCardCart = null;
          cardSession = null;
        }
        _failure(failure);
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
