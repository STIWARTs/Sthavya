import 'package:flutter_test/flutter_test.dart';
import 'package:sthavya_mobile/features/map/data/geocoding_client.dart';
import 'package:sthavya_mobile/features/map/data/routing_client.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';

void main() {
  test('decodes a polyline precision-5 coordinate', () {
    final points = decodePolyline('_p~iF~ps|U');
    expect(points, hasLength(1));
    expect(points.first.latitude, closeTo(38.5, 0.001));
    expect(points.first.longitude, closeTo(-120.2, 0.001));
  });

  test('parses a nominatim result', () {
    final places = parseNominatimResults([
      {
        'display_name': 'Jaistambh Chowk, Raipur',
        'lat': '21.2436',
        'lon': '81.6355',
        'type': 'primary',
      },
    ]);
    expect(places.single.label, contains('Jaistambh'));
    expect(places.single.latitude, closeTo(21.2436, 0.0001));
  });

  test('parses an OSRM route and rejects a failure code', () {
    final plan = parseOsrm({
      'code': 'Ok',
      'routes': [
        {
          'distance': 1200.0,
          'duration': 180.0,
          'geometry': '_p~iF~ps|U_ulLnnqC',
          'legs': [
            {
              'steps': [
                {
                  'distance': 1200,
                  'duration': 180,
                  'name': 'GE Road',
                  'maneuver': {
                    'type': 'turn',
                    'modifier': 'left',
                    'location': [81.63, 21.25],
                  },
                },
              ],
            },
          ],
        },
      ],
    }, TravelMode.driving);
    expect(plan.alternatives.single.distanceMeters, 1200);
    expect(
      plan.alternatives.single.steps.single.instruction,
      contains('GE Road'),
    );
    expect(
      () => parseOsrm({
        'code': 'NoRoute',
        'message': 'No route found.',
      }, TravelMode.walking),
      throwsA(isA<MapServiceException>()),
    );
  });

  test('a point far from a line is off the route', () {
    const line = [GeoPoint(21.24, 81.64), GeoPoint(21.25, 81.65)];
    final near = distanceToPolylineMeters(const GeoPoint(21.245, 81.645), line);
    final far = distanceToPolylineMeters(const GeoPoint(21.30, 81.70), line);
    expect(near, lessThan(50));
    expect(far, greaterThan(50));
  });

  test('snapToPolyline projects near and off-road points onto the segment', () {
    const line = [GeoPoint(21.2400, 81.6400), GeoPoint(21.2500, 81.6400)];
    final onRoad = snapToPolyline(const GeoPoint(21.2450, 81.6401), line);
    expect(onRoad.segmentIndex, 0);
    expect(onRoad.distanceMeters, lessThan(25));
    expect(onRoad.point.latitude, closeTo(21.2450, 0.0002));
    expect(onRoad.point.longitude, closeTo(81.6400, 0.0001));

    final offRoad = snapToPolyline(const GeoPoint(21.2450, 81.6435), line);
    expect(offRoad.distanceMeters, greaterThan(300));
    expect(offRoad.point.longitude, closeTo(81.6400, 0.0001));
  });
}
