import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../core/preferences/preferences_repository.dart';

/// `preferences/{uid}` (owner: Aly). firestore.rules let only the owner read
/// and write her own doc, with validated fields.
class FirestorePreferencesRepository implements PreferencesRepository {
  FirestorePreferencesRepository([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('preferences');
  final CollectionReference<Map<String, dynamic>> _col;

  Preferences? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? Preferences.fromMap({...d.data()!, 'uid': d.id}) : null;

  @override
  Future<Preferences?> get(String uid) async =>
      _from(await _col.doc(uid).get());

  @override
  Stream<Preferences?> watch(String uid) =>
      _col.doc(uid).snapshots().map(_from);

  @override
  Future<void> save(Preferences prefs) =>
      _col.doc(prefs.uid).set(prefs.toMap());
}
