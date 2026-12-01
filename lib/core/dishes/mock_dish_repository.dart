import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'dish_repository.dart';

class MockDishRepository implements DishRepository {
  final _s = MemoryStore<Dish>(SeedData.dishes, (e) => e.id);

  @override
  Future<Dish?> get(String id) async => _s.get(id);
  @override
  Stream<List<Dish>> watchByVendor(String vendorId) => _s.watchAll((d) => d.vendorId == vendorId);
  @override
  Stream<List<Dish>> watchVerifiedDishes() => _s.watchAll((d) => d.vendorVerified && d.isAvailable);
  @override
  Future<void> create(Dish dish) async => _s.put(dish);
  @override
  Future<void> update(Dish dish) async => _s.put(dish);
  @override
  Future<void> delete(String id) async => _s.remove(id);
}
