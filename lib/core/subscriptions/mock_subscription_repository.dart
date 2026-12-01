import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'subscription_repository.dart';

class MockSubscriptionRepository implements SubscriptionRepository {
  final _s = MemoryStore<Subscription>(SeedData.subscriptions, (e) => e.vendorId);

  @override
  Future<Subscription?> get(String vendorId) async => _s.get(vendorId);
  @override
  Stream<Subscription?> watch(String vendorId) => _s.watch(vendorId);
  @override
  Future<void> upsert(Subscription subscription) async => _s.put(subscription);
}
