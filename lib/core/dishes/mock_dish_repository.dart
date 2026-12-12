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
  Future<void> update(Dish dish) async {
    // Mirrors security rules: owner and verification copy are not client-editable.
    final old = _s.get(dish.id);
    if (old == null) throw StateError('dish not found');
    if (old.vendorId != dish.vendorId || old.vendorVerified != dish.vendorVerified) {
      throw StateError('vendorId and vendorVerified are immutable');
    }
    _s.put(dish);
  }
  @override
  Future<void> delete(String id) async => _s.remove(id);
}
