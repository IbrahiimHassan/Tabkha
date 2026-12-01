import '../models/models.dart';

abstract class PromoCodeRepository {
  Future<PromoCode?> get(String code);
  Stream<List<PromoCode>> watchAll();
  Future<void> create(PromoCode promo);
  Future<void> update(PromoCode promo);
}
