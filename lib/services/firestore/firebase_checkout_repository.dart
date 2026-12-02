import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_paymob_sdk/flutter_paymob_sdk.dart';

import '../../core/models/checkout.dart';
import '../../core/models/order.dart';
import '../../core/orders/local_order_repository.dart';
import '../../features/checkout/checkout_repository.dart';

class FirebaseCheckoutRepository implements CheckoutRepository {
  FirebaseCheckoutRepository({
    required this.cache,
    this.callFunction,
    this.openPayment,
    this.currentUserId,
    this.wait,
  });
  final LocalOrderRepository cache;
  final Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)?
  callFunction;
  final Future<String> Function(String, String)? openPayment;
  final String? Function()? currentUserId;
  final Future<void> Function(Duration)? wait;
  String? get _uid => currentUserId != null
      ? currentUserId!()
      : FirebaseAuth.instance.currentUser?.uid;
  final _quotes = <String, String>{};
  final _openedPayments = <String>{};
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

  @override
  Future<CheckoutReceipt> placeOrder(CheckoutReceipt request) async {
    final uid = _uid;
    if (uid == null || uid != request.order.customerId) {
      throw StateError(
        'Sign in with a Firebase customer account to check out.',
      );
    }
    final key = '$uid/${request.order.id}';
    var quoteId = _quotes[key];
    if (quoteId == null) {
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
      if (quote['totalCents'] != request.quote.totalCents ||
          quote['subtotalCents'] != request.quote.subtotalCents ||
          quote['discountCents'] != request.quote.discountCents) {
        throw StateError(
          'Prices or the promo changed. Return to your cart and review your order.',
        );
      }
      quoteId = quote['quoteId'] as String;
      _quotes[key] = quoteId;
    }
    void checkAccount() {
      if (_uid != uid) {
        throw StateError('Your account changed. Please sign in again.');
      }
    }

    checkAccount();
    var status = await _call('getCheckoutStatus', {'quoteId': quoteId});
    if (status['orderId'] == null) {
      if (request.draft.paymentMethod == CheckoutPaymentMethod.cash) {
        await _call('placeCashOrder', {'quoteId': quoteId});
      } else if (!_openedPayments.contains(quoteId)) {
        final session = await _call('createPaymobIntention', {
          'quoteId': quoteId,
        });
        checkAccount();
        if (session['orderId'] == null) {
          final result = await _pay(
            session['publicKey'] as String,
            session['clientSecret'] as String,
          );
          if (result == 'successful' || result == 'pending') {
            _openedPayments.add(quoteId);
          }
          status = await _call('getCheckoutStatus', {'quoteId': quoteId});
          if (status['orderId'] == null &&
              (result == 'cancelled' || result == 'failure')) {
            if (result == 'failure') {
              throw const PaymentDeclinedException(
                'Payment declined. Try again or choose cash.',
              );
            }
            throw StateError('Payment cancelled. Your cart is unchanged.');
          }
        }
      }
      for (var i = 0; i < 30; i++) {
        checkAccount();
        status = await _call('getCheckoutStatus', {'quoteId': quoteId});
        if (status['orderId'] != null) break;
        if (status['paymentStatus'] == 'requires_review') {
          throw StateError(
            'Payment received, but the order needs review. Please do not pay again.',
          );
        }
        if (status['paymentStatus'] == 'declined') {
          _openedPayments.remove(quoteId);
          throw const PaymentDeclinedException(
            'Payment declined. Try again or choose cash.',
          );
        }
        await (wait?.call(const Duration(seconds: 2)) ??
            Future<void>.delayed(const Duration(seconds: 2)));
      }
    }
    checkAccount();
    if (status['orderId'] == null) {
      throw StateError(
        'Payment confirmation is pending. Try again to check its status; do not start another payment.',
      );
    }
    final receipt = _receipt(status);
    try {
      await cache.saveCheckout(receipt);
    } catch (_) {
      /* The server order is already saved. */
    }
    return receipt;
  }

  Future<String> _pay(String publicKey, String clientSecret) async {
    if (openPayment != null) return openPayment!(publicKey, clientSecret);
    final result = await PaymobService().payWithPaymob(
      publicKey: publicKey,
      clientSecret: clientSecret,
      customization: PaymobCustomization(
        appName: 'Tabkha',
        showSaveCard: false,
        saveCardDefault: false,
      ),
    );
    return result.isSuccessful
        ? 'successful'
        : result.isPending
        ? 'pending'
        : result.isCancelled
        ? 'cancelled'
        : 'failure';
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
