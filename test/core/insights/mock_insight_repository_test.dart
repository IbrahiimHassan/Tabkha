import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/insights/mock_insight_repository.dart';
import 'package:tabkha/core/models/models.dart';
import 'package:tabkha/core/orders/local_order_repository.dart';
import 'package:tabkha/core/seed_data.dart';

final _now = DateTime.utc(2026, 12, 9, 12);

Order _order(
  String id, {
  String vendorId = 'cook',
  OrderStatus status = OrderStatus.delivered,
  DateTime? createdAt,
  double subtotal = 100,
  List<OrderItem> items = const [
    OrderItem(dishId: 'koshari', name: 'Koshari', price: 50, quantity: 2),
  ],
}) => Order(
  id: id,
  customerId: 'customer',
  vendorId: vendorId,
  status: status,
  items: items,
  subtotal: subtotal,
  commission: subtotal / 10,
  total: subtotal,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 5, 12),
  updatedAt: _now,
);

/// Deliberately leaks another vendor to exercise the aggregation's owner check.
class _LeakyOrders extends LocalOrderRepository {
  _LeakyOrders(this.values);
  final List<Order> values;
  @override
  Stream<List<Order>> watchForVendor(String vendorId) => Stream.value(values);
}

class _FailedOrders extends LocalOrderRepository {
  @override
  Stream<List<Order>> watchForVendor(String vendorId) =>
      Stream.error(StateError('local storage failed'));
}

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'new cooks receive an immediate honest no-data current report',
    () async {
      final repository = MockInsightRepository(now: () => _now);
      expect(await repository.latest('new-cook'), isNull);
      await repository.requestLatest('new-cook');
      final report = (await repository.latest('new-cook'))!;

      expect(report.vendorId, 'new-cook');
      expect(report.metrics['reportKind'], 'instant');
      expect(report.metrics['completedOrders'], 0);
      expect(report.metrics['grossSales'], 0);
      expect(report.metrics['bestSellingDish'], isNull);
      expect(report.metrics['busiestDay'], isNull);
      expect(report.metrics['dailyOrders'], hasLength(7));
      expect(report.text, contains('No completed orders'));
    },
  );

  test(
    'current reports use only own completed recent orders and monetary cents',
    () async {
      final orders = _LeakyOrders([
        _order('delivered', subtotal: 100.10),
        _order(
          'rated',
          status: OrderStatus.rated,
          subtotal: 55.20,
          items: const [
            OrderItem(
              dishId: 'mahshi',
              name: 'Mahshi',
              price: 55.20,
              quantity: 1,
            ),
          ],
        ),
        _order('cancelled', status: OrderStatus.cancelled),
        _order('rejected', status: OrderStatus.rejected),
        _order('placed', status: OrderStatus.placed),
        _order('foreign', vendorId: 'another-cook', subtotal: 999999),
        _order('old', createdAt: DateTime.utc(2026, 12, 1)),
        _order('future', createdAt: DateTime.utc(2026, 12, 10)),
      ]);
      addTearDown(orders.dispose);
      final repository = MockInsightRepository(orders: orders, now: () => _now);
      await repository.requestLatest('cook');
      final report = (await repository.latest('cook'))!;
      final metrics = report.metrics;

      expect(metrics['orderCount'], 5);
      expect(metrics['completedOrders'], 2);
      expect(metrics['cancelledOrders'], 2);
      expect(metrics['grossSales'], 155.30);
      expect(metrics['unitsSold'], 3);
      expect(metrics['bestSellingDish'], 'Koshari');
      expect(metrics['bestSellingQuantity'], 2);
      expect(metrics['busiestDay'], '2026-12-05');
      expect(metrics['busiestDayOrders'], 2);
      expect(metrics['topDishes'], hasLength(2));
      expect(report.text, isNot(contains('999999')));
    },
  );

  test(
    'refresh incorporates local status changes without duplicate daily reports',
    () async {
      final orders = LocalOrderRepository();
      addTearDown(orders.dispose);
      final repository = MockInsightRepository(orders: orders, now: () => _now);
      await orders.create(_order('today', status: OrderStatus.preparing));
      final emissions = <List<Insight>>[];
      final subscription = repository
          .watchForVendor('cook')
          .listen(emissions.add);
      addTearDown(subscription.cancel);

      await repository.requestLatest('cook');
      await _tick();
      expect((await repository.latest('cook'))!.metrics['completedOrders'], 0);
      await orders.create(_order('today'));
      await repository.requestLatest('cook');
      await repository.requestLatest('cook');
      await _tick();

      final reports = await repository.watchForVendor('cook').first;
      expect(reports, hasLength(1));
      expect(reports.single.metrics['completedOrders'], 1);
      expect(reports.single.metrics['grossSales'], 100);
      expect(emissions.last.single.metrics['completedOrders'], 1);
    },
  );

  test('a local order-read failure propagates instead of inventing an empty report', () async {
    final orders = _FailedOrders();
    addTearDown(orders.dispose);
    final repository = MockInsightRepository(orders: orders, now: () => _now);
    await expectLater(repository.requestLatest('cook'), throwsStateError);
    expect(await repository.latest('cook'), isNull);
  });

  test('device calendar boundaries include local midnight and exclude earlier or future orders', () async {
    final now = DateTime(2026, 12, 9, 1);
    final start = DateTime(2026, 12, 3);
    final orders = _LeakyOrders([
      _order(
        'before-window',
        createdAt: start.subtract(const Duration(milliseconds: 1)),
      ),
      _order('at-midnight', createdAt: start),
      _order('today', createdAt: DateTime(2026, 12, 9, 0, 30)),
      _order('future', createdAt: now.add(const Duration(milliseconds: 1))),
    ]);
    addTearDown(orders.dispose);
    final repository = MockInsightRepository(orders: orders, now: () => now);
    await repository.requestLatest('cook');
    final metrics = (await repository.latest('cook'))!.metrics;
    expect(DateTime.parse(metrics['periodStart'] as String), start.toUtc());
    expect(DateTime.parse(metrics['periodEnd'] as String), now.toUtc());
    expect(metrics['completedOrders'], 2);
    expect(metrics['grossSales'], 200);
    final days = metrics['dailyOrders'] as List;
    expect(days.first, {'date': '2026-12-03', 'orders': 1});
    expect(days.last, {'date': '2026-12-09', 'orders': 1});
  });

  test('top-dish and busiest-day ties are deterministic across repository ordering', () async {
    final orders = _LeakyOrders([
      _order(
        'later-day-first',
        createdAt: DateTime.utc(2026, 12, 6, 12),
        items: const [
          OrderItem(dishId: 'b', name: 'Beta dish', price: 100, quantity: 1),
        ],
      ),
      _order(
        'earlier-day-last',
        createdAt: DateTime.utc(2026, 12, 4, 12),
        items: const [
          OrderItem(dishId: 'a', name: 'Alpha dish', price: 100, quantity: 1),
        ],
      ),
    ]);
    addTearDown(orders.dispose);
    final repository = MockInsightRepository(orders: orders, now: () => _now);
    await repository.requestLatest('cook');
    final metrics = (await repository.latest('cook'))!.metrics;
    expect(metrics['bestSellingDish'], 'Alpha dish');
    expect(metrics['busiestDay'], '2026-12-04');
    expect((metrics['topDishes'] as List).map((dish) => dish['dishId']), [
      'a',
      'b',
    ]);
  });

  test('standalone seeded fixtures retain their supplied report', () async {
    final repository = MockInsightRepository(now: () => _now);
    final before = await repository.latest(SeedData.verifiedCookId);
    await repository.requestLatest(SeedData.verifiedCookId);
    expect(await repository.latest(SeedData.verifiedCookId), same(before));
  });
}
