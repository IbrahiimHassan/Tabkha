import 'dart:async';

import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import '../orders/order_repository.dart';
import 'insight_repository.dart';

class MockInsightRepository implements InsightRepository {
  MockInsightRepository({this.orders, DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final OrderRepository? orders;
  final DateTime Function() _now;
  final _s = MemoryStore<Insight>(SeedData.insights, (e) => e.id);

  @override
  Future<Insight?> latest(String vendorId) async {
    final l = _s.all((i) => i.vendorId == vendorId)
      ..sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
    return l.isEmpty ? null : l.first;
  }

  @override
  Stream<List<Insight>> watchForVendor(String vendorId) =>
      _s.watchAll((i) => i.vendorId == vendorId);
  @override
  Future<void> create(Insight insight) async => _s.put(insight);

  @override
  Future<void> requestLatest(String vendorId) async {
    // Standalone fixtures keep their canned report. The mock app aggregates
    // actual local commerce, including a cook who has never had a report.
    if (orders == null && await latest(vendorId) != null) return;
    final now = _now().toLocal();
    final end = now.toUtc();
    // Mock commerce uses the device's calendar; production uses Africa/Cairo.
    // Construct calendar days instead of subtracting 24-hour durations so the
    // boundary remains midnight across local daylight-saving transitions.
    final start = DateTime(now.year, now.month, now.day - 6);
    String dayKey(DateTime date) =>
        date.toLocal().toIso8601String().substring(0, 10);
    final own = orders == null ? <Order>[] : await _orderSnapshot(vendorId);
    final inPeriod = own
        .where(
          (order) =>
              order.vendorId == vendorId &&
              !order.createdAt.isBefore(start) &&
              !order.createdAt.isAfter(end),
        )
        .toList();
    final completed = inPeriod
        .where(
          (o) =>
              o.status == OrderStatus.delivered ||
              o.status == OrderStatus.rated,
        )
        .toList();
    final days = <String, int>{};
    final dishes = <String, Map<String, dynamic>>{};
    var gross = 0;
    var units = 0;
    for (final order in completed) {
      gross += (order.subtotal * 100).round();
      final key = dayKey(order.createdAt);
      days[key] = (days[key] ?? 0) + 1;
      for (final item in order.items) {
        final entry = dishes.putIfAbsent(
          item.dishId,
          () => {'dishId': item.dishId, 'name': item.name, 'quantity': 0},
        );
        entry['quantity'] = (entry['quantity'] as int) + item.quantity;
        units += item.quantity;
      }
    }
    final top = dishes.values.toList()
      ..sort((a, b) {
        final quantity = (b['quantity'] as int).compareTo(a['quantity'] as int);
        return quantity == 0
            ? (a['dishId'] as String).compareTo(b['dishId'] as String)
            : quantity;
      });
    final busiest = days.entries.toList()
      ..sort((a, b) {
        final count = b.value.compareTo(a.value);
        return count == 0 ? a.key.compareTo(b.key) : count;
      });
    final metrics = <String, dynamic>{
      'reportKind': 'instant',
      'generatedAt': end.toIso8601String(),
      'periodStart': start.toUtc().toIso8601String(),
      'periodEnd': end.toIso8601String(),
      'orderCount': inPeriod.length,
      'completedOrders': completed.length,
      'cancelledOrders': inPeriod
          .where(
            (o) =>
                o.status == OrderStatus.cancelled ||
                o.status == OrderStatus.rejected,
          )
          .length,
      'unitsSold': units,
      'grossSales': gross / 100,
      'bestSellingDish': top.firstOrNull?['name'],
      'bestSellingQuantity': top.firstOrNull?['quantity'] ?? 0,
      'busiestDay': busiest.firstOrNull?.key,
      'busiestDayOrders': busiest.firstOrNull?.value ?? 0,
      'topDishes': top.take(5).toList(),
      'dailyOrders': [
        for (var day = 0; day < 7; day++)
          {
            'date': dayKey(DateTime(start.year, start.month, start.day + day)),
            'orders':
                days[dayKey(
                  DateTime(start.year, start.month, start.day + day),
                )] ??
                0,
          },
      ],
    };
    _s.put(
      Insight(
        vendorId: vendorId,
        weekOf: end,
        metrics: metrics,
        text: completed.isEmpty
            ? 'No completed orders in the last seven days. Complete your first order to discover your best-selling dishes and busiest days.'
            : '${completed.length} completed orders brought in ${gross / 100} EGP. ${top.firstOrNull?['name'] ?? 'Your dishes'} sold best. This demo report uses your local orders.',
      ),
    );
  }

  Future<List<Order>> _orderSnapshot(String vendorId) {
    final result = Completer<List<Order>>();
    StreamSubscription<List<Order>>? subscription;
    subscription = orders!
        .watchForVendor(vendorId)
        .listen(
          (values) {
            if (result.isCompleted) return;
            result.complete(values);
            unawaited(subscription?.cancel());
          },
          onError: (Object error, StackTrace stack) {
            if (result.isCompleted) return;
            result.completeError(error, stack);
            unawaited(subscription?.cancel());
          },
          onDone: () {
            if (!result.isCompleted) {
              result.completeError(StateError('Order history is unavailable.'));
            }
          },
        );
    return result.future;
  }
}
