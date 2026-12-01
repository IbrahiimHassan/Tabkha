import '../models/models.dart';

abstract class SubscriptionRepository {
  Future<Subscription?> get(String vendorId);
  Stream<Subscription?> watch(String vendorId);
  Future<void> upsert(Subscription subscription);
}
