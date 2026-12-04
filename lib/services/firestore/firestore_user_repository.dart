import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../core/users/user_repository.dart';

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('users');
  final CollectionReference<Map<String, dynamic>> _col;

  AppUser? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? AppUser.fromMap(d.data()!) : null;

  @override
  Future<AppUser?> get(String uid) async => _from(await _col.doc(uid).get());
  @override
  Stream<AppUser?> watch(String uid) => _col.doc(uid).snapshots().map(_from);
  @override
  Future<List<AppUser>> list({UserRole? role}) async {
    final q = role == null ? _col : _col.where('role', isEqualTo: role.value);
    return (await q.get()).docs.map((d) => AppUser.fromMap(d.data())).toList();
  }

  @override
  Future<void> create(AppUser user) => _col.doc(user.uid).set(user.toMap());
  @override
  Future<void> update(AppUser user) => _col.doc(user.uid).update({
    'name': user.name,
    'phone': user.phone,
    'photoUrl': user.photoUrl,
    'language': user.language,
  });
}
