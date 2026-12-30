import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sthavya_mobile/features/map/data/geocoding_client.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';

class RoutingClient {
  RoutingClient({http.Client? httpClient, String? baseUrl})
    : _http = httpClient ?? http.Client(),
      _ownsClient = httpClient == null,
      _baseUrl = baseUrl ?? MapConfig.routingBaseUrl;

  final http.Client _http;
  final bool _ownsClient;
  final String _baseUrl;

  void close() {
    if (_ownsClient) _http.close();
  }

  Future<RoutePlan> route({
    required GeoPoint origin,
    required GeoPoint destination,
    required TravelMode mode,
  }) async {
    if (_baseUrl.trim().isEmpty) {
      throw const MapServiceException(
        'Routing is not configured. Set ROUTING_BASE_URL.',
      );
    }
    final profile = switch (mode) {
      TravelMode.driving => 'driving',
      TravelMode.walking => 'walking',
      TravelMode.cycling => 'cycling',
    };
    final path =
        '/route/v1/$profile/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}';
    final uri = Uri.parse('$_baseUrl$path').replace(
      queryParameters: const {
        'overview': 'full',
        'geometries': 'polyline6',
        'steps': 'true',
        'alternatives': 'true',
        'continue_straight': 'false',
      },
    );
    final response = await _http
        .get(uri, headers: const {'User-Agent': MapConfig.geocodingUserAgent})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw MapServiceException('Routing failed (${response.statusCode}).');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const MapServiceException('Routing returned an unexpected body.');
    }
    return parseOsrm(decoded, mode);
  }
}

RoutePlan parseOsrm(Map<String, dynamic> json, TravelMode mode) {
  final code = json['code'];
  if (code != 'Ok') {
    final message = json['message'];
    throw MapServiceException(
      message is String && message.isNotEmpty
          ? message
          : 'Routing service returned $code.',
    );
  }
  final routes = json['routes'];
  if (routes is! List || routes.isEmpty) {
    throw const MapServiceException('The routing service returned no route.');
  }
  final alternatives = <RouteAlternative>[];
  for (final route in routes) {
    if (route is! Map) continue;
    final geometry = route['geometry'];
    final distance = route['distance'];
    final duration = route['duration'];
    if (geometry is! String || distance is! num || duration is! num) continue;
    final points = decodePolyline(geometry, precision: 6);
    if (points.length < 2) continue;
    alternatives.add(
      RouteAlternative(
        distanceMeters: distance.toDouble(),
        durationSeconds: duration.toDouble(),
        geometry: points,
        steps: _steps(route['legs']),
      ),
    );
  }
  if (alternatives.isEmpty) {
    throw const MapServiceException(
      'The routing service returned no geometry.',
    );
  }
  return RoutePlan(mode: mode, alternatives: alternatives);
}

List<RouteStep> _steps(Object? legs) {
  if (legs is! List) return const [];
  final steps = <RouteStep>[];
  for (final leg in legs) {
    if (leg is! Map) continue;
    final rawSteps = leg['steps'];
    if (rawSteps is! List) continue;
    for (final step in rawSteps) {
      if (step is! Map) continue;
      final maneuver = step['maneuver'];
      if (maneuver is! Map) continue;
      final location = maneuver['location'];
      if (location is! List || location.length < 2) continue;
      final lng = location[0];
      final lat = location[1];
      if (lng is! num || lat is! num) continue;
      steps.add(
        RouteStep(
          distanceMeters: (step['distance'] as num?)?.toDouble() ?? 0,
          durationSeconds: (step['duration'] as num?)?.toDouble() ?? 0,
          name: (step['name'] as String?) ?? '',
          type: (maneuver['type'] as String?) ?? 'continue',
          modifier: maneuver['modifier'] as String?,
          location: GeoPoint(lat.toDouble(), lng.toDouble()),
        ),
      );
    }
  }
  return steps;
}
