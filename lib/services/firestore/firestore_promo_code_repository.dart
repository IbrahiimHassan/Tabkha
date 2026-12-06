import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/models/models.dart';
import '../../core/promo_codes/promo_code_repository.dart';
import '../../features/admin/promo_code_form.dart'
    show PromoCodeExistsException;

/// `promoCodes` (owner: Islam), doc id == code. Used by the admin screens
/// (AL-9). usedCount is only ever changed by the checkout Cloud Function, so
/// this class never writes it after creation.
class FirestorePromoCodeRepository implements PromoCodeRepository {
  FirestorePromoCodeRepository([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('promoCodes');

  PromoCode _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      PromoCode.fromMap({...d.data()!, 'code': d.id});

  @override
  Future<PromoCode?> get(String code) async {
    final d = await _col.doc(code.trim().toUpperCase()).get();
    return d.exists ? _from(d) : null;
  }

  @override
  Stream<List<PromoCode>> watchAll() => _col.snapshots().map(
    (s) => s.docs.map(_from).toList()..sort((a, b) => a.code.compareTo(b.code)),
  );

  /// Refuses an existing code (no silent overwrite), atomically.
  @override
  Future<void> create(PromoCode promo) => _db.runTransaction((tx) async {
    final ref = _col.doc(promo.code);
    if ((await tx.get(ref)).exists) throw PromoCodeExistsException(promo.code);
    tx.set(ref, {
      'code': promo.code,
      'percent': promo.percent,
      'maxUses': promo.maxUses,
      'usedCount': 0,
      'active': promo.active,
    });
  });

  /// Only the editable fields: never usedCount (checkout owns it) or code.
  @override
  Future<void> update(PromoCode promo) => _col.doc(promo.code).update({
    'percent': promo.percent,
    'maxUses': promo.maxUses,
    'active': promo.active,
  });
}
