import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/models/subscription.dart';
import 'package:tabkha/core/subscriptions/mock_subscription_repository.dart';
import 'package:tabkha/features/premium/premium_controller.dart';

class _Repository extends MockSubscriptionRepository {
  Completer<void>? gate;
  bool failSave = false;
  bool failWatch = false;
  int writes = 0;
  @override
  Stream<Subscription?> watch(String id) =>
      failWatch ? Stream.error(StateError('offline')) : super.watch(id);
  @override
  Future<void> upsert(Subscription subscription) async {
    writes++;
    await gate?.future;
    if (failSave) throw StateError('offline');
    await super.upsert(subscription);
  }
}

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'activation and downgrade use simulated status and stream updates',
    () async {
      final repo = _Repository();
      final controller = PremiumController(repo, 'cook')..start();
      addTearDown(controller.dispose);
      await _tick();
      expect(controller.premium, false);
      await controller.setPremium(true);
      await _tick();
      expect(controller.premium, true);
      expect(controller.subscription!.status, 'simulated');
      expect(controller.subscription!.renewsAt, isNull);
      expect(controller.subscription!.vendorId, 'cook');
      await controller.setPremium(false);
      await _tick();
      expect(controller.premium, false);
    },
  );

  test(
    'failed and duplicate writes do not change the plan optimistically',
    () async {
      final repo = _Repository()
        ..gate = Completer<void>()
        ..failSave = true;
      final controller = PremiumController(repo, 'cook')..start();
      addTearDown(controller.dispose);
      await _tick();
      final pending = controller.setPremium(true);
      await controller.setPremium(true);
      expect(repo.writes, 1);
      expect(controller.premium, false);
      expect(controller.saving, true);
      repo.gate!.complete();
      await pending;
      expect(controller.premium, false);
      expect(controller.saveFailed, true);
      expect(controller.canChange, true);
    },
  );

  test('managed active Premium cannot be replaced with a simulation', () async {
    final repo = _Repository();
    await repo.upsert(
      const Subscription(vendorId: 'cook', plan: 'premium', status: 'active'),
    );
    final controller = PremiumController(repo, 'cook')..start();
    addTearDown(controller.dispose);
    await _tick();
    expect(controller.managed, true);
    await controller.setPremium(false);
    expect(repo.writes, 1);
    expect(controller.premium, true);
  });

  test('load failures clear entitlement and retry restores it', () async {
    final repo = _Repository()..failWatch = true;
    final controller = PremiumController(repo, 'cook')..start();
    addTearDown(controller.dispose);
    await _tick();
    expect(controller.loadFailed, true);
    expect(controller.canChange, false);
    repo.failWatch = false;
    controller.start();
    await _tick();
    expect(controller.loadFailed, false);
    expect(controller.canChange, true);
  });

  test(
    'a pending write can finish safely after account scope is disposed',
    () async {
      final repo = _Repository()..gate = Completer<void>();
      final controller = PremiumController(repo, 'cook')..start();
      await _tick();
      final pending = controller.setPremium(true);
      controller.dispose();
      repo.gate!.complete();
      await pending;
    },
  );

  test('only known Premium status grants access', () {
    expect(
      hasPremium(
        const Subscription(
          vendorId: 'cook',
          plan: 'premium',
          status: 'expired',
        ),
      ),
      false,
    );
    expect(
      hasPremium(const Subscription(vendorId: 'cook', plan: 'free')),
      false,
    );
    expect(hasPremium(null), false);
    final expires = DateTime.utc(2026, 12, 10);
    final subscription = Subscription(
      vendorId: 'cook',
      plan: 'premium',
      renewsAt: expires,
    );
    expect(
      hasPremium(
        subscription,
        now: expires.subtract(const Duration(seconds: 1)),
      ),
      true,
    );
    expect(hasPremium(subscription, now: expires), false);
    expect(
      hasPremium(subscription, now: expires.add(const Duration(seconds: 1))),
      false,
    );
  });
}
