import '../models/models.dart';
import '../seed_data.dart';
import '../utils/memory_store.dart';
import 'insight_repository.dart';

class MockInsightRepository implements InsightRepository {
  final _s = MemoryStore<Insight>(SeedData.insights, (e) => e.id);

  @override
  Future<Insight?> latest(String vendorId) async {
    final l = _s.all((i) => i.vendorId == vendorId)..sort((a, b) => b.weekOf.compareTo(a.weekOf));
    return l.isEmpty ? null : l.first;
  }

  @override
  Stream<List<Insight>> watchForVendor(String vendorId) => _s.watchAll((i) => i.vendorId == vendorId);
  @override
  Future<void> create(Insight insight) async => _s.put(insight);
}
