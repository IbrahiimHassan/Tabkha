import 'package:geolocator/geolocator.dart';

import '../../features/discovery/home_filter.dart' show GeoPoint2;
import '../../features/discovery/location_source.dart';

/// The phone's GPS via geolocator. Returns null (so Home falls back to Cairo)
/// when location services are off, permission is denied, or there is no
/// trustworthy fix.
class DeviceLocationSource implements LocationSource {
  const DeviceLocationSource({
    this.timeLimit = const Duration(seconds: 8),
    this.maxLastKnownAge = const Duration(minutes: 5),
    this.now,
  });

  final Duration timeLimit;

  /// A cached fix older than this is ignored. It may be from anywhere, e.g.
  /// the Android emulator's default location in California.
  final Duration maxLastKnownAge;

  /// Clock for the age check; defaults to [DateTime.now].
  final DateTime Function()? now;

  @override
  Future<GeoPoint2?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
    } catch (_) {
      return null;
    }
    try {
      // High accuracy may use GPS. Balanced power relies on Wi-Fi and cell
      // location, which often gives no fix (emulators, indoors) before the
      // time limit.
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeLimit,
        ),
      );
      return GeoPoint2(p.latitude, p.longitude);
    } catch (_) {
      return _recentLastKnown();
    }
  }

  Future<GeoPoint2?> _recentLastKnown() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) return null;
      final age = (now ?? DateTime.now)().difference(last.timestamp);
      if (age > maxLastKnownAge) return null;
      return GeoPoint2(last.latitude, last.longitude);
    } catch (_) {
      return null;
    }
  }
}
