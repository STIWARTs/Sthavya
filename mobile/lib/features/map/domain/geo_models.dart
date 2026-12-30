import 'dart:math' as math;

enum PlaceSource { geocoder, savedDemo }

enum TravelMode { driving, walking, cycling }

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() =>
      'GeoPoint(${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)})';
}

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.label,
    required this.latitude,
    required this.longitude,
    required this.source,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final double latitude;
  final double longitude;
  final PlaceSource source;

  GeoPoint get point => GeoPoint(latitude, longitude);
}

class RouteStep {
  const RouteStep({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.name,
    required this.type,
    required this.location,
    this.modifier,
  });

  final double distanceMeters;
  final double durationSeconds;
  final String name;
  final String type;
  final String? modifier;
  final GeoPoint location;

  String get instruction {
    final road = name.trim();
    final turn = [
      if (type != 'new name' && type != 'notification') type,
      if (modifier != null && modifier!.isNotEmpty) modifier,
    ].join(' ');
    if (type == 'arrive') {
      return road.isEmpty ? 'Arrive' : 'Arrive at $road';
    }
    if (type == 'depart') {
      return road.isEmpty ? 'Depart' : 'Head onto $road';
    }
    if (road.isEmpty) {
      if (turn.isEmpty) return 'Continue';
      return '${turn[0].toUpperCase()}${turn.substring(1)}';
    }
    if (turn.isEmpty) return 'Continue on $road';
    final cap = '${turn[0].toUpperCase()}${turn.substring(1)}';
    return '$cap onto $road';
  }
}

class RouteAlternative {
  const RouteAlternative({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometry,
    required this.steps,
  });

  final double distanceMeters;
  final double durationSeconds;
  final List<GeoPoint> geometry;
  final List<RouteStep> steps;
}

class RoutePlan {
  const RoutePlan({required this.mode, required this.alternatives});

  final TravelMode mode;
  final List<RouteAlternative> alternatives;
}

class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    this.heading,
    this.speedMps,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final double? heading;
  final double? speedMps;

  GeoPoint get point => GeoPoint(latitude, longitude);
}

/// Synthetic Raipur bay preview. It is not an OSM parking POI and it is not
/// bookable until search returns a STHAVYA listing.
abstract final class DemoParkingPreview {
  static const title = 'DEMO Civil Lines Bay';
  static const locality = 'Civil Lines, Raipur';
  static const latitude = 21.2414;
  static const longitude = 81.6487;
  static const sampleHourlyRatePaise = 3000;

  static const note =
      'Synthetic DEMO pin for Raipur. Book only if Search parking returns a STHAVYA bay. This is not live availability.';
}

String formatMeters(double meters) {
  if (!meters.isFinite) return '—';
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

String formatSeconds(double seconds) {
  if (!seconds.isFinite || seconds < 0) return '—';
  final mins = (seconds / 60).round();
  if (mins < 1) return '< 1 min';
  if (mins < 60) return '$mins min';
  final hours = mins ~/ 60;
  final rest = mins % 60;
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

double haversineMeters(GeoPoint a, GeoPoint b) {
  const earth = 6371000.0;
  final dLat = _rad(b.latitude - a.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final lat1 = _rad(a.latitude);
  final lat2 = _rad(b.latitude);
  final h =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return 2 * earth * math.asin(math.min(1, math.sqrt(h)));
}

double bearingDegrees(GeoPoint a, GeoPoint b) {
  final lat1 = _rad(a.latitude);
  final lat2 = _rad(b.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final y = math.sin(dLng) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

double distanceToPolylineMeters(GeoPoint point, List<GeoPoint> line) {
  if (line.isEmpty) return double.infinity;
  if (line.length == 1) return haversineMeters(point, line.first);
  var best = double.infinity;
  for (var i = 0; i < line.length - 1; i++) {
    final distance = _distanceToSegmentMeters(point, line[i], line[i + 1]);
    if (distance < best) best = distance;
  }
  return best;
}

({GeoPoint point, double distanceMeters, int segmentIndex}) snapToPolyline(
  GeoPoint point,
  List<GeoPoint> line,
) {
  if (line.isEmpty) {
    return (point: point, distanceMeters: double.infinity, segmentIndex: 0);
  }
  if (line.length == 1) {
    return (
      point: line.first,
      distanceMeters: haversineMeters(point, line.first),
      segmentIndex: 0,
    );
  }
  var best = double.infinity;
  var bestIndex = 0;
  var bestT = 0.0;
  for (var i = 0; i < line.length - 1; i++) {
    final projected = _project(point, line[i], line[i + 1]);
    if (projected.distance < best) {
      best = projected.distance;
      bestIndex = i;
      bestT = projected.t;
    }
  }
  final start = line[bestIndex];
  final end = line[bestIndex + 1];
  final snapped = GeoPoint(
    start.latitude + (end.latitude - start.latitude) * bestT,
    start.longitude + (end.longitude - start.longitude) * bestT,
  );
  return (point: snapped, distanceMeters: best, segmentIndex: bestIndex);
}

double remainingPolylineMeters(GeoPoint point, List<GeoPoint> line) {
  if (line.length < 2) return 0;
  var best = double.infinity;
  var bestIndex = 0;
  var bestT = 0.0;
  for (var i = 0; i < line.length - 1; i++) {
    final projected = _project(point, line[i], line[i + 1]);
    if (projected.distance < best) {
      best = projected.distance;
      bestIndex = i;
      bestT = projected.t;
    }
  }
  final start = line[bestIndex];
  final end = line[bestIndex + 1];
  final lat = start.latitude + (end.latitude - start.latitude) * bestT;
  final lng = start.longitude + (end.longitude - start.longitude) * bestT;
  var total = haversineMeters(GeoPoint(lat, lng), end);
  for (var i = bestIndex + 1; i < line.length - 1; i++) {
    total += haversineMeters(line[i], line[i + 1]);
  }
  return total;
}

int upcomingStepIndex(GeoPoint point, List<RouteStep> steps) {
  if (steps.isEmpty) return 0;
  var best = 0;
  var bestDistance = double.infinity;
  for (var i = 0; i < steps.length; i++) {
    final distance = haversineMeters(point, steps[i].location);
    if (distance < bestDistance) {
      bestDistance = distance;
      best = i;
    }
  }
  if (bestDistance < 30 && best + 1 < steps.length) return best + 1;
  return best;
}

List<GeoPoint> decodePolyline(String encoded, {int precision = 5}) {
  final points = <GeoPoint>[];
  var index = 0;
  var lat = 0;
  var lng = 0;
  final factor = math.pow(10, precision).toDouble();

  while (index < encoded.length) {
    final dLat = _decodeChunk(encoded, index);
    index = dLat.next;
    final dLng = _decodeChunk(encoded, index);
    index = dLng.next;
    lat += dLat.value;
    lng += dLng.value;
    points.add(GeoPoint(lat / factor, lng / factor));
  }
  return points;
}

class _Chunk {
  const _Chunk(this.value, this.next);
  final int value;
  final int next;
}

_Chunk _decodeChunk(String encoded, int index) {
  var shift = 0;
  var result = 0;
  int byte;
  do {
    byte = encoded.codeUnitAt(index++) - 63;
    result |= (byte & 0x1f) << shift;
    shift += 5;
  } while (byte >= 0x20);
  final delta = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
  return _Chunk(delta, index);
}

double _rad(double degrees) => degrees * math.pi / 180;

class _Projection {
  const _Projection(this.distance, this.t);
  final double distance;
  final double t;
}

_Projection _project(GeoPoint point, GeoPoint a, GeoPoint b) {
  final lat0 = _rad(a.latitude);
  double east(GeoPoint g) =>
      (g.longitude - a.longitude) * math.cos(lat0) * 111320;
  double north(GeoPoint g) => (g.latitude - a.latitude) * 110540;
  final px = east(point);
  final py = north(point);
  final bx = east(b);
  final by = north(b);
  final len2 = bx * bx + by * by;
  if (len2 == 0) {
    return _Projection(math.sqrt(px * px + py * py), 0);
  }
  final t = ((px * bx + py * by) / len2).clamp(0.0, 1.0);
  final dx = px - t * bx;
  final dy = py - t * by;
  return _Projection(math.sqrt(dx * dx + dy * dy), t);
}

double _distanceToSegmentMeters(GeoPoint point, GeoPoint a, GeoPoint b) =>
    _project(point, a, b).distance;
