import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'user_repository.dart';

class MockUserRepository implements UserRepository {
  final _s = MemoryStore<AppUser>(SeedData.users, (e) => e.uid);

  @override
  Future<AppUser?> get(String uid) async => _s.get(uid);
  @override
  Stream<AppUser?> watch(String uid) => _s.watch(uid);
  @override
  Future<List<AppUser>> list({UserRole? role}) async =>
      _s.all(role == null ? null : (u) => u.role == role);
  @override
  Future<void> create(AppUser user) async => _s.put(user);
  @override
  Future<void> update(AppUser user) async {
    // Mirrors security rules: role and isAdmin are immutable after registration.
    final old = _s.get(user.uid);
    if (old != null && (old.role != user.role || old.isAdmin != user.isAdmin)) {
      throw StateError('role and isAdmin are immutable');
    }
    _s.put(user);
  }
}
