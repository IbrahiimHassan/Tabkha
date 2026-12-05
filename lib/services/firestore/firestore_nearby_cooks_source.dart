import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';

import '../../core/models/models.dart';
import '../../features/discovery/home_filter.dart';
import '../../features/discovery/nearby_cooks_source.dart';

/// "Cooks near me" over `vendors.geo` (written by `geoDataFor` in
/// services/location/geohash.dart).
///
/// geoflutterfire_plus turns the radius into range queries on the
/// `geo.geohash` prefix of the centre cell and its 8 neighbours, each also
/// filtered by `isVerified == true` (needs a composite index on
/// isVerified + geo.geohash). strictMode then drops the corners outside the
/// exact radius, and we sort by distance.
class FirestoreNearbyCooksSource implements NearbyCooksSource {
  FirestoreNearbyCooksSource([FirebaseFirestore? db])
    : _vendors = GeoCollectionReference<Map<String, dynamic>>(
        (db ?? FirebaseFirestore.instance).collection('vendors'),
      );
  final GeoCollectionReference<Map<String, dynamic>> _vendors;

  static GeoPoint _geoPointOf(Map<String, dynamic> data) {
    final geo = Map<String, dynamic>.from(data['geo'] as Map);
    return GeoPoint(
      (geo['lat'] as num).toDouble(),
      (geo['lng'] as num).toDouble(),
    );
  }

  @override
  Future<NearbyResult> fetch(GeoPoint2 center, double radiusKm) async {
    final docs = await _vendors.fetchWithinWithDistance(
      center: GeoFirePoint(GeoPoint(center.lat, center.lng)),
      radiusInKm: radiusKm,
      field: 'geo',
      geohashField: 'geohash',
      geopointFrom: _geoPointOf,
      queryBuilder: (q) => q.where('isVerified', isEqualTo: true),
      strictMode: true,
    );
    var fromCache = false;
    final cooks = <NearbyCook>[];
    for (final d in docs) {
      fromCache = fromCache || d.documentSnapshot.metadata.isFromCache;
      final data = d.documentSnapshot.data();
      if (data == null) continue;
      final vendor = Vendor.fromMap(data);
      if (!CookFeed.isListable(vendor)) continue;
      cooks.add(NearbyCook(vendor, d.distanceFromCenterInKm));
    }
    cooks.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return NearbyResult(cooks, fromCache: fromCache);
  }
}
