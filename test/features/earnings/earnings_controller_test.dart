import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/ledger/ledger_repository.dart';
import 'package:tabkha/core/ledger/mock_ledger_repository.dart';
import 'package:tabkha/core/models/enums.dart';
import 'package:tabkha/core/models/ledger_entry.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/seed_data.dart';
import 'package:tabkha/features/earnings/earnings_controller.dart';

LedgerEntry _entry(String id, DateTime date, {String vendor = 'cook'}) =>
    LedgerEntry(
      orderId: id,
      vendorId: vendor,
      gross: 100.15,
      commission: 10.02,
      net: 90.13,
      createdAt: date,
    );

class _Ledger implements LedgerRepository {
  final events = StreamController<List<LedgerEntry>>.broadcast();
  int subscriptions = 0;

  @override
  Stream<List<LedgerEntry>> watchForVendor(String vendorId) {
    subscriptions++;
    return events.stream;
  }
}

void main() {
  test('only owned unique ledger records count; filters use delivery calendar boundaries', () async {
    final repository = _Ledger();
    final controller = EarningsController(
      repository: repository,
      vendorId: 'cook',
      now: () => DateTime(2026, 12, 9, 12),
    )..start();
    addTearDown(() async {
      controller.dispose();
      await repository.events.close();
    });
    final monday = _entry('monday', DateTime(2026, 12, 7));
    repository.events.add([
      monday,
      monday,
      _entry('sunday', DateTime(2026, 12, 6, 23, 59, 59)),
      _entry('november', DateTime(2026, 11, 30)),
      _entry('foreign', DateTime(2026, 12, 9), vendor: 'other'),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.loading, isFalse);
    expect(controller.totals.orders, 3);
    expect(controller.totals.gross, 300.45);
    expect(controller.totals.commission, 30.06);
    expect(controller.totals.net, 270.39);
    expect(controller.entries.first.orderId, 'monday');
    controller.selectPeriod(EarningsPeriod.month);
    expect(controller.totals.orders, 2);
    expect(controller.totals.net, 180.26);
    controller.selectPeriod(EarningsPeriod.week);
    expect(controller.entries.single.orderId, 'monday');
    expect(controller.totals.net, 90.13);
    expect(controller.chartBuckets.length, 7);
    expect(controller.chartBuckets.first.net, 90.13);
    expect(
      controller.chartBuckets.skip(1).every((bucket) => bucket.net == 0),
      true,
    );
    expect(controller.weekChangePercent, -50);
  });

  test(
    'stream errors clear amounts; retry opens a fresh subscription',
    () async {
      final repository = _Ledger();
      final controller = EarningsController(
        repository: repository,
        vendorId: 'cook',
      )..start();
      addTearDown(() async {
        controller.dispose();
        await repository.events.close();
      });
      repository.events.add([_entry('one', DateTime(2026, 12, 9))]);
      await Future<void>.delayed(Duration.zero);
      repository.events.addError(StateError('offline'));
      await Future<void>.delayed(Duration.zero);
      expect(controller.error, isA<StateError>());
      expect(controller.entries, isEmpty);
      controller.start();
      expect(controller.loading, isTrue);
      expect(repository.subscriptions, 2);
      repository.events.add([_entry('two', DateTime(2026, 12, 9))]);
      await Future<void>.delayed(Duration.zero);
      expect(controller.error, isNull);
      expect(controller.entries.single.orderId, 'two');
    },
  );

  test('ledger parser rejects malformed and unreconciled revenue', () {
    final valid = {
      'orderId': 'one',
      'vendorId': 'cook',
      'gross': 100,
      'commission': 10,
      'net': 90,
      'createdAt': DateTime(2026, 12, 9),
    };
    expect(LedgerEntry.fromMap(valid).net, 90);
    for (final patch in [
      {'createdAt': null},
      {'net': 100},
      {'gross': double.nan},
      {'commission': -10},
      {'orderId': ''},
    ]) {
      expect(
        () => LedgerEntry.fromMap({...valid, ...patch}),
        throwsFormatException,
      );
    }
  });

  test(
    'mock recognition follows delivery, is immutable, and survives rating',
    () async {
      final orders = LocalOrderRepository();
      final repository = MockLedgerRepository(orders);
      final recognized = <List<LedgerEntry>>[];
      final subscription = repository
          .watchForVendor(SeedData.verifiedCookId)
          .listen(recognized.add);
      addTearDown(() async {
        await subscription.cancel();
        orders.dispose();
      });
      final order = SeedData.orders.first;
      await orders.create(order);
      await Future<void>.delayed(Duration.zero);
      expect(recognized.last, isEmpty);
      await orders.updateStatus(
        order.id,
        OrderStatus.delivered,
        expectedStatus: order.status,
      );
      await Future<void>.delayed(Duration.zero);
      final delivered = recognized.last.single;
      expect(delivered.gross, order.subtotal);
      expect(
        delivered.net,
        ((order.subtotal - order.commission) * 100).round() / 100,
      );
      await orders.updateStatus(
        order.id,
        OrderStatus.rated,
        expectedStatus: OrderStatus.delivered,
      );
      await Future<void>.delayed(Duration.zero);
      expect(recognized.last.single, same(delivered));
      final reread = await repository
          .watchForVendor(SeedData.verifiedCookId)
          .first;
      expect(reread.single, same(delivered));
      expect(await repository.watchForVendor('other').first, isEmpty);
    },
  );
}
