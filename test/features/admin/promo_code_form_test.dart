import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/promo_codes/mock_promo_code_repository.dart';
import 'package:tabkha/features/admin/admin_promo_codes_controller.dart';
import 'package:tabkha/features/admin/promo_code_form.dart';

PromoCode _p(
  String code, {
  int percent = 10,
  int max = 100,
  int used = 0,
  bool active = true,
}) => PromoCode(
  code: code,
  percent: percent,
  maxUses: max,
  usedCount: used,
  active: active,
);

void main() {
  group('validation', () {
    test('code: 3-20 letters/digits, any case, trimmed', () {
      expect(validatePromoCode(' summer20 '), isNull);
      expect(normalizePromoCode(' summer20 '), 'SUMMER20');
      expect(validatePromoCode(''), PromoFieldError.codeRequired);
      expect(validatePromoCode('   '), PromoFieldError.codeRequired);
      for (final bad in ['AB', 'SUMMER 20', 'SUMMER-20', 'كود123', 'A' * 21]) {
        expect(validatePromoCode(bad), PromoFieldError.codeFormat, reason: bad);
      }
      expect(validatePromoCode('A' * 20), isNull);
    });

    test('percent: whole number 1..100', () {
      for (final ok in ['1', '20', '100', ' 50 ']) {
        expect(validatePercent(ok), isNull, reason: ok);
      }
      for (final bad in ['', '0', '101', '12.5', '-5', 'ten', '1e2']) {
        expect(validatePercent(bad), PromoFieldError.percent, reason: bad);
      }
    });

    test(
      'maxUses: whole number 1..100000, and not below usedCount when editing',
      () {
        expect(validateMaxUses('150'), isNull);
        expect(validateMaxUses('100000'), isNull);
        for (final bad in ['', '0', '100001', '2.5', 'x']) {
          expect(validateMaxUses(bad), PromoFieldError.maxUses, reason: bad);
        }
        expect(
          validateMaxUses('119', usedCount: 120),
          PromoFieldError.belowUsed,
        );
        expect(validateMaxUses('120', usedCount: 120), isNull);
      },
    );
  });

  group('status and summary', () {
    test('exhausted when usedCount reaches maxUses; live = active and not exhausted', () {
      expect(isExhausted(_p('A', max: 10, used: 10)), isTrue);
      expect(isExhausted(_p('A', max: 10, used: 9)), isFalse);
      expect(isLive(_p('A', max: 10, used: 9)), isTrue);
      expect(isLive(_p('A', max: 10, used: 10)), isFalse);
      expect(isLive(_p('A', active: false)), isFalse);
    });

    test('redeemed percent is floored and capped', () {
      expect(redeemedPercent(_p('A', max: 100, used: 16)), 16);
      expect(redeemedPercent(_p('A', max: 3, used: 2)), 66);
      expect(redeemedPercent(_p('A', max: 10, used: 12)), 100);
    });

    test('summary: live / total and the sum of usedCount', () {
      final s = PromoSummary.of([
        _p('A', used: 84),
        _p('B', max: 250, used: 250),
        _p('C', max: 200, used: 120),
        _p('D', used: 3, active: false),
      ]);
      expect((s.live, s.total, s.redeemed), (2, 4, 457));
    });
  });

  group('AdminPromoCodesController (mock repository)', () {
    test(
      'create refuses an existing code, in any case, and never overwrites it',
      () async {
        final repo = MockPromoCodeRepository();
        final c = AdminPromoCodesController(promos: repo);
        addTearDown(c.dispose);
        expect(
          await c.create(code: 'welcome10', percent: 50, maxUses: 5),
          PromoSaveResult.codeTaken,
        );
        final kept = (await repo.get('WELCOME10'))!;
        expect((kept.percent, kept.maxUses, kept.usedCount), (10, 100, 1));
      },
    );

    test('create stores an active code with usedCount 0', () async {
      final repo = MockPromoCodeRepository();
      final c = AdminPromoCodesController(promos: repo);
      addTearDown(c.dispose);
      expect(
        await c.create(code: ' summer20', percent: 20, maxUses: 150),
        PromoSaveResult.saved,
      );
      final p = (await repo.get('SUMMER20'))!;
      expect(
        (p.code, p.percent, p.maxUses, p.usedCount, p.active),
        ('SUMMER20', 20, 150, 0, true),
      );
    });

    test('edit keeps usedCount from the latest stored code and refuses maxUses below it', () async {
      final repo = MockPromoCodeRepository();
      await repo.create(_p('MAADI50', percent: 50, max: 200, used: 120));
      final c = AdminPromoCodesController(promos: repo);
      addTearDown(c.dispose);
      // A redemption happened after the admin opened the form.
      await repo.update((await repo.get('MAADI50'))!.copyWith(usedCount: 121));
      expect(
        await c.edit('MAADI50', percent: 40, maxUses: 120),
        PromoSaveResult.belowUsed,
      );
      expect(
        await c.edit('MAADI50', percent: 40, maxUses: 300),
        PromoSaveResult.saved,
      );
      final p = (await repo.get('MAADI50'))!;
      expect((p.percent, p.maxUses, p.usedCount), (40, 300, 121));
    });

    test(
      'an exhausted code cannot be switched on; switching off works',
      () async {
        final repo = MockPromoCodeRepository();
        await repo.create(_p('RAMADAN15', max: 250, used: 250, active: false));
        final c = AdminPromoCodesController(promos: repo);
        addTearDown(c.dispose);
        expect(await c.setActive('RAMADAN15', true), PromoSaveResult.failed);
        expect((await repo.get('RAMADAN15'))!.active, isFalse);
        expect(await c.setActive('WELCOME10', false), PromoSaveResult.saved);
        expect((await repo.get('WELCOME10'))!.active, isFalse);
      },
    );
  });
}
