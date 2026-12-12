import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint;
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';

import '../../core/models/vendor.dart';

/// Builds the `geo` map stored on a vendor: lat, lng and the geohash used for
/// the customers' "cooks near me" query.
GeoData geoDataFor(double lat, double lng) => GeoData(
  lat: lat,
  lng: lng,
  geohash: GeoFirePoint(GeoPoint(lat, lng)).geohash,
);
