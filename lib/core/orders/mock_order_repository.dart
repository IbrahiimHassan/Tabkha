import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'order_repository.dart';

class MockOrderRepository implements OrderRepository {
  final _s = MemoryStore<Order>(SeedData.orders, (e) => e.id);

  @override
  Future<Order?> get(String id) async => _s.get(id);
  @override
  Stream<Order?> watch(String id) => _s.watch(id);
  @override
  Stream<List<Order>> watchForCustomer(String customerId) =>
      _s.watchAll((o) => o.customerId == customerId);
  @override
  Stream<List<Order>> watchForVendor(String vendorId) => _s.watchAll((o) => o.vendorId == vendorId);
  @override
  Future<void> create(Order order) async => _s.put(order);

  @override
  Future<void> updateStatus(String orderId, OrderStatus status, {String? by}) async {
    final o = _s.get(orderId);
    if (o == null) return;
    final now = DateTime.now();
    _s.put(o.copyWith(
      status: status,
      updatedAt: now,
      statusHistory: [...o.statusHistory, StatusEntry(status: status, at: now, by: by)],
    ));
  }
}
