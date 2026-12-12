import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/checkout/card_payment.dart';
import '../../features/checkout/card_input.dart';

enum CardPaymentOutcome { pending, declined, authenticationRequired }

class CardPaymentResponse {
  const CardPaymentResponse(this.outcome, {this.challengeUrl});
  final CardPaymentOutcome outcome;
  final Uri? challengeUrl;
}

/// Memory-only payment credentials; never serialize or log this object.
class PaymobCardSession {
  const PaymobCardSession(this.paymentToken);
  final String paymentToken;
  @override
  String toString() => 'PaymobCardSession(redacted)';
}

/// Uses the Intention retrieval and card-payment requests used by Paymob's
/// Android SDK 1.10.1. Intention creation remains on our existing backend.
class PaymobCardGateway {
  PaymobCardGateway({this.client});
  final http.Client? client;

  Future<Map<String, dynamic>> _request(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    final transport = client ?? http.Client();
    try {
      final request = http.Request(method, uri)
        ..followRedirects = false
        ..headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final response = await (() async => http.Response.fromStream(
        await transport.send(request),
      ))().timeout(const Duration(seconds: 25));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        // Never expose a gateway response body; it may echo entered card data.
        if (response.statusCode >= 400 &&
            response.statusCode < 500 &&
            response.statusCode != 408 &&
            response.statusCode != 429) {
          throw const CardPaymentUnavailable();
        }
        throw const PaymentConfirmationPending();
      }
      final value = jsonDecode(response.body);
      if (value is! Map<String, dynamic>) {
        throw const PaymentConfirmationPending();
      }
      return value;
    } finally {
      if (client == null) transport.close();
    }
  }

  Future<PaymobCardSession> prepare({
    required String publicKey,
    required String clientSecret,
    required int totalCents,
  }) async {
    if (!RegExp(r'^(egy_)?pk_test_').hasMatch(publicKey) ||
        clientSecret.isEmpty) {
      throw const CardPaymentUnavailable();
    }
    try {
      final data = await _request(
        'GET',
        Uri(
          scheme: 'https',
          host: 'accept.paymob.com',
          pathSegments: [
            'v1',
            'intention',
            'element',
            publicKey,
            clientSecret,
            '',
          ],
        ),
      );
      final keys = data['payment_keys'];
      final intention = data['intention_detail'];
      final methods = data['payment_methods'];
      final sandboxMethods =
          methods is List &&
          methods.isNotEmpty &&
          methods.every((method) => method is Map && method['live'] == false);
      final hasLiveMethod =
          methods is List &&
          methods.any((method) => method is Map && method['live'] == true);
      if (keys is! Map ||
          keys['live'] == true ||
          hasLiveMethod ||
          (keys['live'] != false && !sandboxMethods) ||
          keys['card'] is! String ||
          (keys['card'] as String).isEmpty ||
          intention is! Map ||
          intention['amount'] != totalCents ||
          intention['currency'] != 'EGP') {
        throw const CardPaymentUnavailable();
      }
      return PaymobCardSession(keys['card'] as String);
    } catch (_) {
      // Preparation has not submitted a card and can safely be retried.
      throw const CardPaymentUnavailable();
    }
  }

  Future<CardPaymentResponse> pay(
    PaymobCardSession session,
    CardPaymentDetails card,
  ) async {
    if (!validCardNumber(card.number) ||
        card.holder.trim().isEmpty ||
        !validCardExpiry('${card.expiryMonth}/${card.expiryYear}') ||
        cardDigits(card.cvv).length != cardCvvLength(card.number)) {
      throw const CardPaymentUnavailable();
    }
    Map<String, dynamic> response;
    try {
      response = await _request(
        'POST',
        Uri.https('accept.paymob.com', '/api/acceptance/payments/pay'),
        body: {
          'payment_token': session.paymentToken,
          'source': {
            'subtype': 'CARD',
            'identifier': cardDigits(card.number),
            'sourceholder_name': card.holder.trim(),
            'expiry_month': cardDigits(card.expiryMonth),
            'expiry_year': cardDigits(card.expiryYear),
            'cvn': cardDigits(card.cvv),
            'save_card': false,
          },
        },
      );
    } on CardPaymentUnavailable {
      rethrow;
    } catch (_) {
      // A timeout can occur after Paymob accepted the card. Check the existing
      // payment on our backend; never automatically repeat the POST.
      return const CardPaymentResponse(CardPaymentOutcome.pending);
    }

    for (final key in [
      'redirection_url',
      'redirect_url',
      'redirecy_url',
      'redirect',
      'iframe_redirection_url',
    ]) {
      final raw = response[key];
      if (raw is String && raw.isNotEmpty) {
        final uri = Uri.tryParse(raw);
        if (uri == null || !isSecureChallengeUrl(uri)) {
          return const CardPaymentResponse(CardPaymentOutcome.pending);
        }
        return CardPaymentResponse(
          CardPaymentOutcome.authenticationRequired,
          challengeUrl: uri,
        );
      }
    }
    if (_false(response['success']) && _false(response['pending'])) {
      return const CardPaymentResponse(CardPaymentOutcome.declined);
    }
    // Even an immediate successful response is provisional. The verified
    // webhook and getCheckoutStatus remain the only authority for the order.
    return const CardPaymentResponse(CardPaymentOutcome.pending);
  }

  static bool _false(Object? value) => value == false || value == 'false';

  static bool isSecureChallengeUrl(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      (!uri.hasPort || uri.port == 443);
}
