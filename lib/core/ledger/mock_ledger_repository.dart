import '../models/enums.dart';
import '../models/ledger_entry.dart';
import '../orders/order_repository.dart';
import 'ledger_repository.dart';

/// Mirrors recognition on delivery for local commerce, including saved orders.
/// Live mode uses FirestoreLedgerRepository instead of this order adapter.
class MockLedgerRepository implements LedgerRepository {
  MockLedgerRepository(this.orders);

  final OrderRepository orders;
  final _entries = <String, LedgerEntry>{};

  @override
  Stream<List<LedgerEntry>> watchForVendor(String vendorId) =>
      orders.watchForVendor(vendorId).map((orders) {
        for (final order in orders) {
          if (order.vendorId != vendorId ||
              (order.status != OrderStatus.delivered &&
                  order.status != OrderStatus.rated)) {
            continue;
          }
          final deliveredAt = order.statusHistory
              .where((entry) => entry.status == OrderStatus.delivered)
              .firstOrNull
              ?.at;
          if (deliveredAt == null) continue;
          try {
            final gross = (order.subtotal * 100).round();
            final commission = (order.commission * 100).round();
            final entry = LedgerEntry.fromMap({
              'orderId': order.id,
              'vendorId': vendorId,
              'gross': gross / 100,
              'commission': commission / 100,
              'net': (gross - commission) / 100,
              'createdAt': deliveredAt,
            });
            _entries.putIfAbsent('${order.vendorId}/${order.id}', () => entry);
          } on FormatException {
            // Invalid local fixtures must not become invented revenue.
          }
        }
        return _entries.values
            .where((entry) => entry.vendorId == vendorId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });
}
