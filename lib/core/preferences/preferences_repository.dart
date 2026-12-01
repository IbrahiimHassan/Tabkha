import '../models/models.dart';

abstract class PreferencesRepository {
  Future<Preferences?> get(String uid);
  Stream<Preferences?> watch(String uid);
  Future<void> save(Preferences prefs);
}
