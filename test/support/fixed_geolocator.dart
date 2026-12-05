import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

/// GPS that always answers with one position, for full-app tests that go
/// through the real DeviceLocationSource.
class FixedGeolocator extends GeolocatorPlatform {
  FixedGeolocator(this.lat, this.lng);
  final double lat;
  final double lng;

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.whileInUse;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: lat,
    longitude: lng,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => null;
}

/// Installs [FixedGeolocator] at ([lat], [lng]) for the current test.
void useFixedGps(double lat, double lng) {
  final original = GeolocatorPlatform.instance;
  GeolocatorPlatform.instance = FixedGeolocator(lat, lng);
  addTearDown(() => GeolocatorPlatform.instance = original);
}

/// Seeded kitchens' locations.
const kNasrCity = (lat: 30.0626, lng: 31.3300); // Hanan Homemade
const kMaadi = (lat: 29.9602, lng: 31.2569); // Umm Karim's Kitchen
