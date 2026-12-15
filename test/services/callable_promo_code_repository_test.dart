import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/services/functions/callable_promo_code_repository.dart';

void main() {
  test('a valid code becomes a PromoCode with its percent', () async {
    String? asked;
    final repo = CallablePromoCodeRepository(call: (c) async {
      asked = c;
      return {'valid': true, 'code': '25OFF', 'percent': 25};
    });
    final p = await repo.get(' 25off ');
    expect(asked, '25OFF');
    expect(p!.code, '25OFF');
    expect(p.percent, 25);
    expect(p.active, isTrue);
    expect(p.usedCount < p.maxUses, isTrue);
  });

  test('an invalid code is null', () async {
    final repo = CallablePromoCodeRepository(call: (_) async => {'valid': false});
    expect(await repo.get('NOPE'), isNull);
  });

  test('a failed check throws, so the cart can say it is unavailable', () async {
    final repo = CallablePromoCodeRepository(call: (_) async => throw StateError('offline'));
    expect(repo.get('X'), throwsStateError);
  });
}
