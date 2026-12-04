import '../../core/models/checkout.dart';

/// A card entry exists only for the duration of a payment request. It is never
/// part of a checkout draft, receipt, route argument, or persisted order.
class CardPaymentDetails {
  const CardPaymentDetails({
    required this.number,
    required this.holder,
    required this.expiryMonth,
    required this.expiryYear,
    required this.cvv,
  });

  final String number;
  final String holder;
  final String expiryMonth;
  final String expiryYear;
  final String cvv;

  @override
  String toString() => 'CardPaymentDetails(redacted)';
}

/// The screen receives readiness/expiry, never the gateway's payment token.
class CardPaymentSession {
  const CardPaymentSession({
    required this.expiresAt,
    this.confirmationPending = false,
  });

  final DateTime expiresAt;
  final bool confirmationPending;
  bool get isExpired => !DateTime.now().isBefore(expiresAt);
}

typedef CardAuthentication = Future<void> Function(Uri challengeUrl);

abstract interface class CardCheckoutRepository {
  Future<CardPaymentSession> prepareCardPayment(CheckoutReceipt request);
  Future<CheckoutReceipt> placeCardOrder(
    CheckoutReceipt request, {
    CardPaymentDetails? card,
    required CardAuthentication authenticate,
  });
}

class PaymentConfirmationPending implements Exception {
  const PaymentConfirmationPending();
}

class CardPaymentUnavailable implements Exception {
  const CardPaymentUnavailable();
}

class PaymentReviewRequired implements Exception {
  const PaymentReviewRequired();
}
