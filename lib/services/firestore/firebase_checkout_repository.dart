import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/models/checkout.dart';
import '../../core/models/order.dart';
import '../../core/orders/local_order_repository.dart';
import '../../features/checkout/card_payment.dart';
import '../../features/checkout/checkout_repository.dart';
import '../payments/paymob_card_gateway.dart';

class _ServerQuote {
  const _ServerQuote(this.id, this.expiresAt);
  final String id;
  final DateTime expiresAt;
}

class FirebaseCheckoutRepository
    implements CheckoutRepository, CardCheckoutRepository {
  FirebaseCheckoutRepository({
    required this.cache,
    this.callFunction,
    PaymobCardGateway? cardGateway,
    this.currentUserId,
    this.wait,
  }) : _cardGateway = cardGateway ?? PaymobCardGateway();

  final LocalOrderRepository cache;
  final Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)?
  callFunction;
  final PaymobCardGateway _cardGateway;
  final String? Function()? currentUserId;
  final Future<void> Function(Duration)? wait;
  String? get _uid => currentUserId != null
      ? currentUserId!()
      : FirebaseAuth.instance.currentUser?.uid;
  final _quotes = <String, _ServerQuote>{};
  final _preparedCards = <String, PaymobCardSession>{};
  final _submittedCards = <String>{};
  final _inFlight = <String>{};
  late final _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');

  @override
  bool get isAvailable => true;

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, dynamic> data,
  ) async {
    if (callFunction != null) return callFunction!(name, data);
    final response = await _functions.httpsCallable(name).call<dynamic>(data);
    return Map<String, dynamic>.from(response.data as Map);
  }

  String _checkOwner(CheckoutReceipt request) {
    final uid = _uid;
    if (uid == null || uid != request.order.customerId) {
      throw StateError(
        'Sign in with a Firebase customer account to check out.',
      );
    }
    return uid;
  }

  void _checkAccount(String uid) {
    if (_uid != uid) {
      throw StateError('Your account changed. Please sign in again.');
    }
  }

  Future<_ServerQuote> _quote(CheckoutReceipt request, String uid) async {
    final key = '$uid/${request.order.id}';
    final existing = _quotes[key];
    if (existing != null &&
        (DateTime.now().isBefore(existing.expiresAt) ||
            _submittedCards.contains(existing.id))) {
      return existing;
    }
    final quote = await _call('quoteCheckout', {
      'vendorId': request.order.vendorId,
      'items': [
        for (final item in request.order.items)
          {'dishId': item.dishId, 'quantity': item.quantity},
      ],
      'promoCode': request.order.promoCode,
      'deliveryMethod': request.draft.deliveryMethod.name,
      'address': request.draft.address?.toMap(),
      'scheduledFor': request.draft.scheduledFor?.toUtc().toIso8601String(),
    });
    _checkAccount(uid);
    if (quote['totalCents'] != request.quote.totalCents ||
        quote['subtotalCents'] != request.quote.subtotalCents ||
        quote['discountCents'] != request.quote.discountCents ||
        (quote['deliveryFeeCents'] != null &&
            quote['deliveryFeeCents'] != request.quote.deliveryFeeCents)) {
      throw StateError(
        'Prices or the promo changed. Return to your cart and review your order.',
      );
    }
    final result = _ServerQuote(
      quote['quoteId'] as String,
      DateTime.parse(quote['expiresAt'] as String),
    );
    _quotes[key] = result;
    return result;
  }

  Future<Map<String, dynamic>> _status(String quoteId) =>
      _call('getCheckoutStatus', {'quoteId': quoteId});

  @override
  Future<CardPaymentSession> prepareCardPayment(CheckoutReceipt request) async {
    final uid = _checkOwner(request);
    final quote = await _quote(request, uid);
    final status = await _status(quote.id);
    _checkAccount(uid);
    if (status['paymentStatus'] == 'requires_review') {
      throw const PaymentReviewRequired();
    }
    if (status['orderId'] != null || _submittedCards.contains(quote.id)) {
      return CardPaymentSession(
        expiresAt: quote.expiresAt,
        confirmationPending: true,
      );
    }
    if (!_preparedCards.containsKey(quote.id)) {
      final intention = await _call('createPaymobIntention', {
        'quoteId': quote.id,
      });
      _checkAccount(uid);
      if (intention['orderId'] != null) {
        return CardPaymentSession(
          expiresAt: quote.expiresAt,
          confirmationPending: true,
        );
      }
      final prepared = await _cardGateway.prepare(
        publicKey: intention['publicKey'] as String,
        clientSecret: intention['clientSecret'] as String,
        totalCents: request.quote.totalCents,
      );
      _checkAccount(uid);
      _preparedCards[quote.id] = prepared;
    }
    return CardPaymentSession(expiresAt: quote.expiresAt);
  }

  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt request) =>
      _placeOrder(request);

  @override
  Future<CheckoutReceipt> placeCardOrder(
    CheckoutReceipt request, {
    CardPaymentDetails? card,
    required CardAuthentication authenticate,
  }) => _placeOrder(request, card: card, authenticate: authenticate);

  Future<CheckoutReceipt> _placeOrder(
    CheckoutReceipt request, {
    CardPaymentDetails? card,
    CardAuthentication? authenticate,
  }) async {
    final uid = _checkOwner(request);
    final key = '$uid/${request.order.id}';
    if (!_inFlight.add(key)) throw const PaymentConfirmationPending();
    _ServerQuote? activeQuote;
    try {
      final quote = await _quote(request, uid);
      activeQuote = quote;
      var status = await _status(quote.id);
      _checkAccount(uid);
      if (status['paymentStatus'] == 'requires_review') {
        throw const PaymentReviewRequired();
      }
      if (status['orderId'] == null) {
        if (request.draft.paymentMethod == CheckoutPaymentMethod.cash) {
          await _call('placeCashOrder', {'quoteId': quote.id});
        } else if (!_submittedCards.contains(quote.id)) {
          final prepared = _preparedCards[quote.id];
          if (prepared == null ||
              card == null ||
              authenticate == null ||
              !DateTime.now().isBefore(quote.expiresAt)) {
            throw const CardPaymentUnavailable();
          }
          _checkAccount(uid);
          // Set before the network request: a lost response must never charge
          // again when the user checks the same payment's status.
          _submittedCards.add(quote.id);
          CardPaymentResponse result;
          try {
            result = await _cardGateway.pay(prepared, card);
          } on CardPaymentUnavailable {
            _submittedCards.remove(quote.id);
            _preparedCards.remove(quote.id);
            rethrow;
          } catch (_) {
            result = const CardPaymentResponse(CardPaymentOutcome.pending);
          }
          _preparedCards.remove(quote.id);
          _checkAccount(uid);
          if (result.outcome == CardPaymentOutcome.authenticationRequired) {
            try {
              await authenticate(result.challengeUrl!);
            } catch (_) {
              // Closing or losing the authentication view is not a payment
              // failure. A late verified callback may still confirm the order.
            }
          }
          _checkAccount(uid);
          status = await _status(quote.id);
          if (status['orderId'] == null &&
              result.outcome == CardPaymentOutcome.declined) {
            _submittedCards.remove(quote.id);
            throw const PaymentDeclinedException();
          }
        }
        for (var i = 0; i < 30; i++) {
          _checkAccount(uid);
          status = await _status(quote.id);
          if (status['orderId'] != null) break;
          if (status['paymentStatus'] == 'requires_review') {
            throw const PaymentReviewRequired();
          }
          if (status['paymentStatus'] == 'declined' &&
              status['state'] == 'payment_failed') {
            _submittedCards.remove(quote.id);
            _preparedCards.remove(quote.id);
            throw const PaymentDeclinedException();
          }
          await (wait?.call(const Duration(seconds: 2)) ??
              Future<void>.delayed(const Duration(seconds: 2)));
        }
      }
      _checkAccount(uid);
      if (status['orderId'] == null) throw const PaymentConfirmationPending();
      final receipt = _receipt(status);
      _preparedCards.remove(quote.id);
      try {
        await cache.saveCheckout(receipt);
      } catch (_) {
        // The confirmed server order remains authoritative if local caching fails.
      }
      return receipt;
    } catch (failure) {
      if (failure is PaymentReviewRequired) rethrow;
      if (_uid == uid &&
          activeQuote != null &&
          _submittedCards.contains(activeQuote.id)) {
        // Once card submission starts, even a failed status request must keep
        // retries attached to the same payment instead of preparing a new one.
        throw const PaymentConfirmationPending();
      }
      rethrow;
    } finally {
      _inFlight.remove(key);
    }
  }

  CheckoutReceipt _receipt(Map<String, dynamic> response) {
    final order = Map<String, dynamic>.from(response['order'] as Map);
    order['createdAt'] = DateTime.parse(order['createdAt'] as String);
    order['updatedAt'] = DateTime.parse(order['updatedAt'] as String);
    order['statusHistory'] = [
      for (final entry in order['statusHistory'] as List)
        {
          ...Map<String, dynamic>.from(entry as Map),
          'at': DateTime.parse(entry['at'] as String),
        },
    ];
    final details = Map<String, dynamic>.from(response['details'] as Map);
    final draft = Map<String, dynamic>.from(details['draft'] as Map);
    draft['scheduledFor'] = draft['scheduledFor'] == null
        ? null
        : DateTime.parse(draft['scheduledFor'] as String);
    details['draft'] = draft;
    return CheckoutReceipt.fromOrder(Order.fromMap(order), details);
  }

  @override
  Future<CheckoutReceipt?> getReceipt(String orderId) async {
    final response = await _call('getCheckoutStatus', {'quoteId': orderId});
    return response['orderId'] == null ? null : _receipt(response);
  }
}
