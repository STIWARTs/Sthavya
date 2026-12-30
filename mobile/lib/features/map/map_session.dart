import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';
import 'package:sthavya_mobile/features/map/data/geocoding_client.dart';
import 'package:sthavya_mobile/features/map/data/routing_client.dart';
import 'package:sthavya_mobile/features/map/data/selected_place_store.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/location_controller.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';

class CameraCommand {
  const CameraCommand({
    required this.token,
    required this.latitude,
    required this.longitude,
    required this.zoom,
    required this.tilt,
    required this.bearing,
    this.fitPoints = const [],
  });

  final int token;
  final double latitude;
  final double longitude;
  final double zoom;
  final double tilt;
  final double bearing;
  final List<GeoPoint> fitPoints;
}

class MapSession extends ChangeNotifier {
  MapSession({
    LocationController? location,
    GeocodingClient? geocoding,
    RoutingClient? routing,
    SelectedPlaceStore? store,
  }) : location = location ?? LocationController(),
       _geocoding = geocoding ?? GeocodingClient(),
       _routing = routing ?? RoutingClient(),
       _store = store ?? SelectedPlaceStore(),
       _ownsLocation = location == null {
    this.location.addListener(_onLocation);
  }

  final LocationController location;
  final GeocodingClient _geocoding;
  final RoutingClient _routing;
  final SelectedPlaceStore _store;
  final bool _ownsLocation;

  bool is3d = false;
  bool follow = true;
  bool navigating = false;
  bool showDemoSheet = false;
  MapStyleChoice style = MapStyleChoice.streets;
  String? terrainNote;
  GeoPoint? selectedPoint;
  String? selectedAddress;
  bool addressLoading = false;
  String? addressError;
  List<PlaceSuggestion> suggestions = const [];
  PlaceSuggestion? lastSearched;
  bool suggestionsLoading = false;
  String? suggestionsError;
  GeoPoint? destination;
  String? destinationLabel;
  GeoPoint? routeOrigin;
  GeoPoint? _routeDestination;
  RoutePlan? route;
  bool _preNav3d = false;
  int alternativeIndex = 0;
  TravelMode travelMode = TravelMode.driving;
  bool routeLoading = false;
  String? routeError;
  String? navMessage;
  int cameraToken = 0;
  double cameraLat = DemoParkingPreview.latitude;
  double cameraLng = DemoParkingPreview.longitude;
  double cameraZoom = 13.4;
  double cameraTilt = 0;
  double cameraBearing = 0;
  List<GeoPoint> cameraFit = const [];

  Timer? _debounce;
  int _searchGen = 0;
  DateTime _lastRecalc = DateTime.fromMillisecondsSinceEpoch(0);
  GeoPoint? _previousFix;

  CameraCommand get camera => CameraCommand(
    token: cameraToken,
    latitude: cameraLat,
    longitude: cameraLng,
    zoom: cameraZoom,
    tilt: cameraTilt,
    bearing: cameraBearing,
    fitPoints: cameraFit,
  );

  RouteAlternative? get activeRoute {
    final plan = route;
    if (plan == null || plan.alternatives.isEmpty) return null;
    return plan.alternatives[alternativeIndex.clamp(
      0,
      plan.alternatives.length - 1,
    )];
  }

  String get styleUrl {
    if (is3d) return MapConfig.threeDStyleUrl;
    return mapStyleUrl(style);
  }

  void syncCameraFromController({
    required double latitude,
    required double longitude,
    required double zoom,
    required double bearing,
    required double tilt,
  }) {
    cameraLat = latitude;
    cameraLng = longitude;
    cameraZoom = zoom;
    cameraBearing = bearing;
    cameraTilt = tilt;
  }

  void focus(
    double latitude,
    double longitude, {
    double zoom = 16,
    List<GeoPoint> fit = const [],
  }) {
    cameraLat = latitude;
    cameraLng = longitude;
    cameraZoom = zoom;
    cameraTilt = is3d ? 45 : 0;
    cameraBearing = navigating ? cameraBearing : 0;
    cameraFit = fit;
    cameraToken++;
    notifyListeners();
  }

  void toggle3d() {
    is3d = !is3d;
    if (is3d && style != MapStyleChoice.streets) {
      style = MapStyleChoice.streets;
    }
    terrainNote = null;
    focus(
      cameraLat,
      cameraLng,
      zoom: is3d ? (cameraZoom < 16 ? 16.4 : cameraZoom) : cameraZoom,
    );
  }

  void setStyle(MapStyleChoice next) {
    style = next;
    if (is3d && next != MapStyleChoice.streets) {
      is3d = false;
      cameraTilt = 0;
      cameraToken++;
    }
    terrainNote = null;
    notifyListeners();
  }

  void onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      final recent = _recentSuggestion();
      suggestions = recent != null ? [recent] : const [];
      suggestionsLoading = false;
      suggestionsError = null;
      notifyListeners();
      return;
    }
    final local = _localMatches(query);
    if (query.trim().length < 3) {
      suggestions = local;
      suggestionsLoading = false;
      suggestionsError = null;
      notifyListeners();
      return;
    }
    suggestionsLoading = true;
    suggestions = local;
    notifyListeners();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final gen = ++_searchGen;
      try {
        final remote = await _geocoding.search(query);
        if (gen != _searchGen) return;
        suggestions = [...local, ...remote];
        suggestionsError = null;
      } catch (error) {
        if (gen != _searchGen) return;
        suggestions = local;
        suggestionsError = error.toString();
      } finally {
        if (gen == _searchGen) {
          suggestionsLoading = false;
          notifyListeners();
        }
      }
    });
  }

  PlaceSuggestion? _recentSuggestion() => lastSearched;

  void showRecentSuggestions() {
    _debounce?.cancel();
    final recent = _recentSuggestion();
    suggestions = recent != null ? [recent] : const [];
    suggestionsLoading = false;
    suggestionsError = null;
    notifyListeners();
  }

  void clearSuggestions() {
    _debounce?.cancel();
    suggestions = const [];
    suggestionsLoading = false;
    suggestionsError = null;
    notifyListeners();
  }

  Future<void> selectSuggestion(PlaceSuggestion place) async {
    suggestions = const [];
    lastSearched = PlaceSuggestion(
      label: place.label,
      subtitle: 'Last searched',
      latitude: place.latitude,
      longitude: place.longitude,
      source: place.source,
    );
    selectedPoint = place.point;
    selectedAddress = place.label;
    addressError = null;
    showDemoSheet = false;
    destination = place.point;
    destinationLabel = place.label;
    focus(
      place.latitude,
      place.longitude,
      zoom: cameraZoom < 15.5 ? 15.5 : cameraZoom,
    );
    await _store.write(
      SavedPlace(
        label: place.label,
        latitude: place.latitude,
        longitude: place.longitude,
      ),
    );
  }

  void clearPinnedLocation() {
    selectedPoint = null;
    selectedAddress = null;
    destination = null;
    destinationLabel = null;
    addressError = null;
    route = null;
    routeError = null;
    notifyListeners();
  }

  Future<void> selectMapPoint(GeoPoint point) async {
    selectedPoint = point;
    selectedAddress = null;
    addressLoading = true;
    addressError = null;
    showDemoSheet = false;
    destination = point;
    notifyListeners();
    try {
      final label = await _geocoding.reverse(point);
      selectedAddress = label;
      destinationLabel = label;
      addressError = null;
      await _store.write(
        SavedPlace(
          label: label,
          latitude: point.latitude,
          longitude: point.longitude,
        ),
      );
    } catch (error) {
      addressError = error.toString();
      destinationLabel =
          'Pin ${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
    } finally {
      addressLoading = false;
      notifyListeners();
    }
  }

  void openDemoSheet() {
    showDemoSheet = true;
    destination = const GeoPoint(
      DemoParkingPreview.latitude,
      DemoParkingPreview.longitude,
    );
    destinationLabel = DemoParkingPreview.title;
    focus(
      DemoParkingPreview.latitude,
      DemoParkingPreview.longitude,
      zoom: 16.5,
    );
  }

  void closeDemoSheet() {
    if (!showDemoSheet) return;
    showDemoSheet = false;
    notifyListeners();
  }

  Future<void> recenter() async {
    follow = true;
    final fix = await location.requestFix();
    if (fix == null) return;
    if (navigating) {
      final active = activeRoute;
      final snapped = (active != null && active.geometry.length >= 2)
          ? snapToPolyline(fix.point, active.geometry)
          : null;
      final carPos = (snapped != null && snapped.distanceMeters <= 25)
          ? snapped.point
          : fix.point;
      GeoPoint lookTarget = active?.geometry.last ?? carPos;
      if (snapped != null && snapped.distanceMeters <= 25 && active != null) {
        double acc = 0;
        var from = snapped.point;
        for (var i = snapped.segmentIndex + 1; i < active.geometry.length; i++) {
          final next = active.geometry[i];
          acc += haversineMeters(from, next);
          lookTarget = next;
          from = next;
          if (acc >= 45) break;
        }
      }
      final heading =
          ((fix.speedMps ?? 0) > 1.5 && fix.heading != null)
          ? fix.heading!
          : (haversineMeters(carPos, lookTarget) > 1
                ? bearingDegrees(carPos, lookTarget)
                : cameraBearing);
      cameraLat = carPos.latitude + (lookTarget.latitude - carPos.latitude) * 0.28;
      cameraLng = carPos.longitude + (lookTarget.longitude - carPos.longitude) * 0.28;
      cameraZoom = 18.4;
      cameraTilt = 60;
      cameraBearing = heading;
      cameraFit = const [];
      cameraToken++;
      notifyListeners();
      return;
    }
    focus(fix.latitude, fix.longitude, zoom: 16.5);
  }

  void noteUserGesture() {
    if (!navigating || !follow) return;
    follow = false;
    notifyListeners();
  }

  Future<void> calculateRoute({
    GeoPoint? fallbackOrigin,
    bool fitCamera = true,
  }) async {
    final target = destination;
    if (target == null) {
      routeError = 'Choose a destination on the map first.';
      route = null;
      notifyListeners();
      return;
    }
    var gps = location.fix ?? await location.requestFix();
    GeoPoint? originPoint;
    if (gps != null) {
      originPoint = gps.point;
    } else if (fallbackOrigin != null &&
        haversineMeters(fallbackOrigin, target) >= 15) {
      originPoint = fallbackOrigin;
    }
    if (originPoint == null) {
      route = null;
      routeOrigin = null;
      _routeDestination = null;
      routeError =
          location.message ??
          'Current GPS location is unavailable, so no route was drawn.';
      notifyListeners();
      return;
    }
    routeOrigin = originPoint;
    _routeDestination = target;
    routeLoading = true;
    routeError = null;
    notifyListeners();
    try {
      final plan = await _routing.route(
        origin: originPoint,
        destination: target,
        mode: travelMode,
      );
      route = plan;
      alternativeIndex = 0;
      if (fitCamera) {
        final line = plan.alternatives.first.geometry;
        focus(
          target.latitude,
          target.longitude,
          zoom: 15,
          fit: [originPoint, ...line, target],
        );
      }
    } catch (error) {
      route = null;
      routeError = error.toString();
      notifyListeners();
    } finally {
      routeLoading = false;
      notifyListeners();
    }
  }

  Future<void> setTravelMode(TravelMode mode) async {
    travelMode = mode;
    notifyListeners();
    if (destination != null) await calculateRoute();
  }

  void selectAlternative(int index) {
    final plan = route;
    if (plan == null || index < 0 || index >= plan.alternatives.length) return;
    alternativeIndex = index;
    final line = plan.alternatives[index].geometry;
    final end = destination;
    focus(
      end?.latitude ?? cameraLat,
      end?.longitude ?? cameraLng,
      zoom: cameraZoom,
      fit: line,
    );
  }

  Future<void> startNavigation({GeoPoint? fallbackOrigin}) async {
    final target = destination;
    if (target == null) {
      navMessage = 'Select a parking bay first.';
      notifyListeners();
      return;
    }
    final liveGps = location.fix;
    final destChanged =
        _routeDestination == null ||
        haversineMeters(_routeDestination!, target) > 15;
    final originStale =
        liveGps != null &&
        (routeOrigin == null || haversineMeters(routeOrigin!, liveGps.point) > 100);
    if (route == null || destChanged || originStale) {
      await calculateRoute(fallbackOrigin: fallbackOrigin, fitCamera: false);
    }
    final active = activeRoute;
    if (active == null || active.geometry.isEmpty) {
      navMessage = routeError ?? 'Could not calculate route to this bay.';
      notifyListeners();
      return;
    }

    final rawStart = location.fix?.point ?? routeOrigin ?? active.geometry.first;
    final snapped = snapToPolyline(rawStart, active.geometry);
    final isOnRoad = snapped.distanceMeters <= 25;
    final startPoint = isOnRoad ? snapped.point : rawStart;

    // Look ~60m ahead along the route from the snapped road position so the
    // camera faces cleanly down the actual road.
    GeoPoint lookTarget = active.geometry.last;
    if (isOnRoad) {
      double acc = 0;
      var from = snapped.point;
      for (var i = snapped.segmentIndex + 1; i < active.geometry.length; i++) {
        final next = active.geometry[i];
        acc += haversineMeters(from, next);
        lookTarget = next;
        from = next;
        if (acc >= 60) break;
      }
    } else {
      lookTarget = active.geometry.first;
    }

    final initialBearing =
        (isOnRoad && location.fix?.heading != null && (location.fix?.speedMps ?? 0) > 1.5)
        ? location.fix!.heading!
        : bearingDegrees(startPoint, lookTarget);

    _preNav3d = is3d;
    navigating = true;
    follow = true;
    navMessage = null;
    is3d = true;
    if (style != MapStyleChoice.streets) {
      style = MapStyleChoice.streets;
    }
    if (isOnRoad) {
      // Offset camera slightly ahead so the car sits in the lower-middle of the screen.
      final camLat =
          startPoint.latitude + (lookTarget.latitude - startPoint.latitude) * 0.35;
      final camLng =
          startPoint.longitude + (lookTarget.longitude - startPoint.longitude) * 0.35;
      cameraLat = camLat;
      cameraLng = camLng;
      cameraZoom = 18.4;
      cameraTilt = 60;
      cameraBearing = initialBearing;
      cameraFit = const [];
    } else {
      // User is off the mapped road network (e.g. inside a village lane or compound).
      // Frame both the user's car and the start of the mapped road so nothing looks cut off.
      cameraLat = (startPoint.latitude + active.geometry.first.latitude) / 2;
      cameraLng = (startPoint.longitude + active.geometry.first.longitude) / 2;
      cameraZoom = 16.0;
      cameraTilt = 40;
      cameraBearing = initialBearing;
      cameraFit = [startPoint, active.geometry.first];
    }
    cameraToken++;
    notifyListeners();

    if (location.fix != null) {
      await location.startTracking();
    }
  }

  Future<void> cancelNavigation() async {
    navigating = false;
    follow = false;
    navMessage = null;
    is3d = _preNav3d;
    cameraTilt = is3d ? 45 : 0;
    cameraBearing = 0;
    cameraFit = const [];
    cameraToken++;
    await location.stopTracking();
    notifyListeners();
  }

  void clearRoute() {
    route = null;
    routeOrigin = null;
    _routeDestination = null;
    routeError = null;
    alternativeIndex = 0;
    navigating = false;
    follow = false;
    is3d = _preNav3d;
    cameraTilt = is3d ? 45 : 0;
    cameraBearing = 0;
    cameraToken++;
    location.stopTracking();
    notifyListeners();
  }

  void _onLocation() {
    final fix = location.fix;
    if (fix == null || !navigating || route == null) {
      notifyListeners();
      return;
    }
    final active = activeRoute;
    if (active != null && active.geometry.length >= 2) {
      final off = distanceToPolylineMeters(fix.point, active.geometry);
      final due =
          DateTime.now().difference(_lastRecalc) > const Duration(seconds: 20);
      if (off > 50 && due && !routeLoading) {
        _lastRecalc = DateTime.now();
        calculateRoute();
      }
    }
    if (follow) {
      final active = activeRoute;
      final snapped = (active != null && active.geometry.length >= 2)
          ? snapToPolyline(fix.point, active.geometry)
          : null;
      final carPos = (snapped != null && snapped.distanceMeters <= 25)
          ? snapped.point
          : fix.point;
      final heading =
          (fix.speedMps ?? 0) > 1.5 && fix.heading != null
          ? fix.heading
          : (snapped != null &&
                    snapped.distanceMeters <= 25 &&
                    snapped.segmentIndex + 1 < active!.geometry.length
                ? bearingDegrees(
                    carPos,
                    active.geometry[snapped.segmentIndex + 1],
                  )
                : (_previousFix == null
                      ? null
                      : bearingDegrees(_previousFix!, fix.point)));
      cameraLat = carPos.latitude;
      cameraLng = carPos.longitude;
      cameraZoom = 18.4;
      cameraTilt = is3d ? 60 : 45;
      cameraBearing = heading ?? cameraBearing;
      cameraFit = const [];
      cameraToken++;
    }
    _previousFix = fix.point;
    notifyListeners();
  }

  List<PlaceSuggestion> _localMatches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return [
      for (final dest in DemoDestination.raipurSamples)
        if (dest.label.toLowerCase().contains(q))
          PlaceSuggestion(
            label: dest.label,
            subtitle: 'Saved DEMO place',
            latitude: dest.latitude,
            longitude: dest.longitude,
            source: PlaceSource.savedDemo,
          ),
    ];
  }

  @override
  void dispose() {
    _debounce?.cancel();
    location.removeListener(_onLocation);
    if (_ownsLocation) location.dispose();
    _geocoding.close();
    _routing.close();
    super.dispose();
  }
}
