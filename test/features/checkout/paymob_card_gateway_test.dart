import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabkha/features/checkout/card_payment.dart';
import 'package:tabkha/services/payments/paymob_card_gateway.dart';

const details = CardPaymentDetails(
  number: '5123456789012346',
  holder: 'Sara Ali',
  expiryMonth: '12',
  expiryYear: '30',
  cvv: '123',
);

Map<String, dynamic> intention() => {
  'payment_keys': {'live': false, 'card': 'paymob-payment-token'},
  'intention_detail': {'amount': 27000, 'currency': 'EGP'},
};

void main() {
  test(
    'retrieves a sandbox card token with public key and client secret',
    () async {
      final api = PaymobCardGateway(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url.toString(),
            'https://accept.paymob.com/v1/intention/element/egy_pk_test_fixture/client-fixture/',
          );
          expect(request.body, isEmpty);
          expect(request.headers.containsKey('authorization'), false);
          return http.Response(jsonEncode(intention()), 200);
        }),
      );
      final session = await api.prepare(
        publicKey: 'egy_pk_test_fixture',
        clientSecret: 'client-fixture',
        totalCents: 27000,
      );
      expect(session.paymentToken, 'paymob-payment-token');
      expect(session.toString(), isNot(contains(session.paymentToken)));
      expect(details.toString(), isNot(contains(details.number)));
    },
  );

  test('refuses live keys, live tokens, and changed gateway amounts', () async {
    var calls = 0;
    final payload = intention();
    final api = PaymobCardGateway(
      client: MockClient((_) async {
        calls++;
        return http.Response(jsonEncode(payload), 200);
      }),
    );
    await expectLater(
      api.prepare(
        publicKey: 'egy_pk_live_fixture',
        clientSecret: 'client',
        totalCents: 27000,
      ),
      throwsA(isA<CardPaymentUnavailable>()),
    );
    expect(calls, 0);
    (payload['payment_keys'] as Map)['live'] = true;
    await expectLater(
      api.prepare(
        publicKey: 'egy_pk_test_fixture',
        clientSecret: 'client',
        totalCents: 27000,
      ),
      throwsA(isA<CardPaymentUnavailable>()),
    );
    (payload['payment_keys'] as Map)['live'] = false;
    await expectLater(
      api.prepare(
        publicKey: 'egy_pk_test_fixture',
        clientSecret: 'client',
        totalCents: 1,
      ),
      throwsA(isA<CardPaymentUnavailable>()),
    );
  });

  test(
    'submits the custom fields directly to Paymob without following redirects',
    () async {
      final api = PaymobCardGateway(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.toString(),
            'https://accept.paymob.com/api/acceptance/payments/pay',
          );
          expect(request.followRedirects, false);
          final body = jsonDecode(request.body) as Map;
          expect(body, {
            'payment_token': 'paymob-payment-token',
            'source': {
              'subtype': 'CARD',
              'identifier': details.number,
              'sourceholder_name': details.holder,
              'expiry_month': '12',
              'expiry_year': '30',
              'cvn': '123',
              'save_card': false,
            },
          });
          return http.Response('{"success":true,"pending":false}', 200);
        }),
      );
      final result = await api.pay(
        const PaymobCardSession('paymob-payment-token'),
        details,
      );
      expect(result.outcome, CardPaymentOutcome.pending);
    },
  );

  test('a lost response never becomes a retryable decline', () async {
    final api = PaymobCardGateway(
      client: MockClient((_) async {
        throw http.ClientException('Connection lost');
      }),
    );
    final result = await api.pay(const PaymobCardSession('token'), details);
    expect(result.outcome, CardPaymentOutcome.pending);
  });

  test('recognizes explicit declines and secure bank challenges', () async {
    var payload = {'success': 'false', 'pending': 'false'};
    final api = PaymobCardGateway(
      client: MockClient((_) async => http.Response(jsonEncode(payload), 200)),
    );
    expect(
      (await api.pay(const PaymobCardSession('token'), details)).outcome,
      CardPaymentOutcome.declined,
    );
    payload = {'redirect_url': 'https://bank.example/authenticate'};
    final result = await api.pay(const PaymobCardSession('token'), details);
    expect(result.outcome, CardPaymentOutcome.authenticationRequired);
    expect(result.challengeUrl!.host, 'bank.example');
    payload = {'redirect_url': 'http://bank.example/authenticate'};
    expect(
      (await api.pay(const PaymobCardSession('token'), details)).challengeUrl,
      isNull,
    );
  });

  test('gateway error bodies containing card data are never exposed', () async {
    final api = PaymobCardGateway(
      client: MockClient(
        (_) async =>
            http.Response('{"error":"${details.number} ${details.cvv}"}', 400),
      ),
    );
    await expectLater(
      api.pay(const PaymobCardSession('token'), details),
      throwsA(isA<CardPaymentUnavailable>()),
    );
  });

  test(
    'bank authentication accepts only HTTPS URLs without embedded credentials',
    () {
      for (final raw in [
        'http://bank.example',
        'javascript:alert(1)',
        'https://user:password@bank.example',
        'https://bank.example:8080',
      ]) {
        expect(PaymobCardGateway.isSecureChallengeUrl(Uri.parse(raw)), false);
      }
      expect(
        PaymobCardGateway.isSecureChallengeUrl(
          Uri.parse('https://bank.example'),
        ),
        true,
      );
    },
  );
}
