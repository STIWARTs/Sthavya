import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';

class MapServiceException implements Exception {
  const MapServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

class GeocodingClient {
  GeocodingClient({http.Client? httpClient, String? baseUrl, String? userAgent})
    : _http = httpClient ?? http.Client(),
      _ownsClient = httpClient == null,
      _baseUrl = baseUrl ?? MapConfig.geocodingBaseUrl,
      _userAgent = userAgent ?? MapConfig.geocodingUserAgent;

  final http.Client _http;
  final bool _ownsClient;
  final String _baseUrl;
  final String _userAgent;
  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);

  void close() {
    if (_ownsClient) _http.close();
  }

  Future<List<PlaceSuggestion>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];
    final body = await _get('/search', {
      'format': 'jsonv2',
      'q': trimmed,
      'limit': '6',
      'addressdetails': '1',
      'countrycodes': 'in',
      'viewbox': '81.20,21.40,81.85,21.10',
      'bounded': '0',
    });
    if (body is! List) {
      throw const MapServiceException('Geocoder returned an unexpected list.');
    }
    return parseNominatimResults(body);
  }

  Future<String> reverse(GeoPoint point) async {
    final body = await _get('/reverse', {
      'format': 'jsonv2',
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
    });
    if (body is Map) {
      final name = body['display_name'];
      if (name is String && name.isNotEmpty) return name;
      final error = body['error'];
      if (error is String) throw MapServiceException(error);
    }
    throw const MapServiceException('No address was returned for that point.');
  }

  Future<Object?> _get(String path, Map<String, String> query) async {
    if (_baseUrl.trim().isEmpty) {
      throw const MapServiceException(
        'Geocoding is not configured. Set GEOCODING_BASE_URL.',
      );
    }
    final wait =
        const Duration(seconds: 1) - DateTime.now().difference(_lastCall);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    _lastCall = DateTime.now();
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final response = await _http
        .get(
          uri,
          headers: {
            'User-Agent': _userAgent,
            'Accept': 'application/json',
            'Accept-Language': 'en',
          },
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw MapServiceException('Geocoder failed (${response.statusCode}).');
    }
    return jsonDecode(response.body);
  }
}

List<PlaceSuggestion> parseNominatimResults(List<dynamic> rows) {
  final places = <PlaceSuggestion>[];
  for (final row in rows) {
    if (row is! Map) continue;
    final name = row['display_name'];
    final lat = double.tryParse('${row['lat']}');
    final lng = double.tryParse('${row['lon']}');
    if (name is! String || lat == null || lng == null) continue;
    final type = row['type'];
    places.add(
      PlaceSuggestion(
        label: name,
        subtitle: type is String ? type : 'Place',
        latitude: lat,
        longitude: lng,
        source: PlaceSource.geocoder,
      ),
    );
  }
  return places;
}
