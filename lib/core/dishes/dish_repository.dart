import '../models/models.dart';

abstract class DishRepository {
  Future<Dish?> get(String id);
  Stream<List<Dish>> watchByVendor(String vendorId);

  /// Customer queries: vendorVerified == true (and available).
  Stream<List<Dish>> watchVerifiedDishes();

  Future<void> create(Dish dish);
  Future<void> update(Dish dish);
  Future<void> delete(String id);
}
