import '../../core/seed_data.dart';
import '../../core/models/models.dart';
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

/// In-memory version over the seed vendors (or [vendors] in tests).
class MockNearbyCooksSource implements NearbyCooksSource {
  MockNearbyCooksSource([List<Vendor>? vendors])
    : vendors = vendors ?? SeedData.vendors;
  List<Vendor> vendors;

  /// Set to make the next fetches fail, as if the network were down.
  Object? error;

  @override
  Future<NearbyResult> fetch(GeoPoint2 center, double radiusKm) async {
    if (error != null) throw error!;
    return NearbyResult(CookFeed.nearby(vendors, center, radiusKm));
  }
}
