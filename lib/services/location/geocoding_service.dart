import 'dart:convert';

import 'package:http/http.dart' as http;

class GeoPoint2 {
  final double lat;
  final double lng;
  const GeoPoint2(this.lat, this.lng);
}

/// Address <-> lat/lng via OpenStreetMap Nominatim (no API key).
/// Nominatim usage policy: max 1 req/sec and a identifying User-Agent.
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<GeoPoint2?> geocode(String address) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': address,
      'format': 'json',
      'limit': '1',
    });
    final res = await _client.get(
      uri,
      headers: {'User-Agent': 'TabkhaApp/1.0'},
    );
    if (res.statusCode != 200) return null;
    final list = jsonDecode(res.body) as List<dynamic>;
    if (list.isEmpty) return null;
    final m = list.first as Map<String, dynamic>;
    return GeoPoint2(
      double.parse(m['lat'] as String),
      double.parse(m['lon'] as String),
    );
  }

  /// The street address for a pinned point (reverse geocoding), or null when
  /// nothing is known there. Throws when the network fails.
  Future<String?> reverse(double lat, double lng) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': '$lat',
      'lon': '$lng',
      'format': 'json',
      'zoom': '18',
    });
    final res = await _client.get(
      uri,
      headers: {'User-Agent': 'TabkhaApp/1.0'},
    );
    if (res.statusCode != 200) return null;
    final m = jsonDecode(res.body);
    if (m is! Map<String, dynamic>) return null;
    final name = m['display_name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }
}
