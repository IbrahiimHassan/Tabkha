import '../models/models.dart';

abstract class UserRepository {
  Future<AppUser?> get(String uid);
  Stream<AppUser?> watch(String uid);
  Future<List<AppUser>> list({UserRole? role});
  Future<void> create(AppUser user);
  Future<void> update(AppUser user);
}
