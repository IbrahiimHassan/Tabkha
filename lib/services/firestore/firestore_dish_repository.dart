import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';

class FirestoreDishRepository implements DishRepository {
  FirestoreDishRepository([FirebaseFirestore? db])
    : _col = (db ?? FirebaseFirestore.instance).collection('dishes');
  final CollectionReference<Map<String, dynamic>> _col;

  Dish? _from(DocumentSnapshot<Map<String, dynamic>> d) =>
      d.exists ? Dish.fromMap(d.data()!) : null;
  List<Dish> _list(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Dish.fromMap(d.data())).toList();

  @override
  Future<Dish?> get(String id) async => _from(await _col.doc(id).get());

  @override
  Stream<List<Dish>> watchByVendor(String vendorId) =>
      _col.where('vendorId', isEqualTo: vendorId).snapshots().map(_list);

  @override
  Stream<List<Dish>> watchVerifiedDishes() => _col
      .where('vendorVerified', isEqualTo: true)
      .where('isAvailable', isEqualTo: true)
      .snapshots()
      .map(_list);

  @override
  Future<void> create(Dish dish) => _col.doc(dish.id).set(dish.toMap());

  /// Writes only the cook-editable fields: id, vendorId and vendorVerified are
  /// protected by the security rules.
  @override
  Future<void> update(Dish d) => _col.doc(d.id).update({
    'titleAr': d.titleAr,
    'titleEn': d.titleEn,
    'descAr': d.descAr,
    'descEn': d.descEn,
    'price': d.price,
    'photoUrl': d.photoUrl,
    'tags': d.tags,
    'allergens': d.allergens,
    'servings': d.servings,
    'isAvailable': d.isAvailable,
  });

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}
