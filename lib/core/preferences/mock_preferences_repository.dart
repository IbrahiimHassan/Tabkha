import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'preferences_repository.dart';

class MockPreferencesRepository implements PreferencesRepository {
  final _s = MemoryStore<Preferences>(SeedData.preferences, (e) => e.uid);

  @override
  Future<Preferences?> get(String uid) async => _s.get(uid);
  @override
  Stream<Preferences?> watch(String uid) => _s.watch(uid);
  @override
  Future<void> save(Preferences prefs) async => _s.put(prefs);
}
