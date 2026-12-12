import 'home_filter.dart';

/// Where the customer is. Returns null when location is denied, switched off
/// or fails, and Customer Home then falls back to [kCairoDefault].
abstract class LocationSource {
  Future<GeoPoint2?> current();
}

/// Always "denied": used in tests and wherever GPS is not available.
class NoLocationSource implements LocationSource {
  const NoLocationSource();
  @override
  Future<GeoPoint2?> current() async => null;
}

/// A fixed position, for tests and the mock backend.
class FixedLocationSource implements LocationSource {
  const FixedLocationSource(this.point);
  final GeoPoint2 point;
  @override
  Future<GeoPoint2?> current() async => point;
}
