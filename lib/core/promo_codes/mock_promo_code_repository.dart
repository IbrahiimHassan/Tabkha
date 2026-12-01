import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'promo_code_repository.dart';

class MockPromoCodeRepository implements PromoCodeRepository {
  final _s = MemoryStore<PromoCode>(SeedData.promoCodes, (e) => e.code);

  @override
  Future<PromoCode?> get(String code) async => _s.get(code.toUpperCase());
  @override
  Stream<List<PromoCode>> watchAll() => _s.watchAll();
  @override
  Future<void> create(PromoCode promo) async => _s.put(promo);
  @override
  Future<void> update(PromoCode promo) async => _s.put(promo);
}
