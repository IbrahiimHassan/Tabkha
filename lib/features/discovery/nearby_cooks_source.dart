import '../../core/seed_data.dart';
import '../../core/models/models.dart';
import '../../core/vendors/vendor_repository.dart';
import 'home_filter.dart';

/// Result of a nearby query. [fromCache] is true when the backend answered
/// from its offline cache, so Home shows the "no connection" banner.
class NearbyResult {
  final List<NearbyCook> cooks;
  final bool fromCache;
  const NearbyResult(this.cooks, {this.fromCache = false});
}

/// Verified cooks within a radius of a point, nearest first.
/// Firestore: `FirestoreNearbyCooksSource` (geohash query on `vendors.geo`).
abstract class NearbyCooksSource {
  Future<NearbyResult> fetch(GeoPoint2 center, double radiusKm);
}

/// In-memory version. [MockNearbyCooksSource.live] reads the app's mock
/// [VendorRepository], so admin approvals show up on Home in MOCK mode; the
/// default constructor uses a fixed list (seed vendors) for tests.
class MockNearbyCooksSource implements NearbyCooksSource {
  MockNearbyCooksSource([List<Vendor>? vendors])
    : _fixed = vendors ?? SeedData.vendors,
      _repository = null;

  MockNearbyCooksSource.live(VendorRepository repository)
    : _fixed = const [],
      _repository = repository;

  final List<Vendor> _fixed;
  final VendorRepository? _repository;

  /// Set to make the next fetches fail, as if the network were down.
  Object? error;

  @override
  Future<NearbyResult> fetch(GeoPoint2 center, double radiusKm) async {
    if (error != null) throw error!;
    final repo = _repository;
    final vendors = repo == null
        ? _fixed
        : await repo.list(status: VerificationStatus.verified);
    return NearbyResult(CookFeed.nearby(vendors, center, radiusKm));
  }
}
