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
  bool showDemoSheet = true;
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
  RoutePlan? route;
  int alternativeIndex = 0;
  TravelMode travelMode = TravelMode.driving;
  bool routeLoading = false;
  String? routeError;
  String? navMessage;
  int cameraToken = 0;
  double cameraLat = DemoParkingPreview.latitude;
  double cameraLng = DemoParkingPreview.longitude;
  double cameraZoom = 15;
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
    if (is3d) return MapConfig.lightStyleUrl;
    return mapStyleUrl(style);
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
    cameraTilt = is3d ? 60 : 0;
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
    terrainNote = is3d
        ? '3D buildings use OpenStreetMap heights in the Liberty style. Android MapLibre does not expose a terrain mesh in maplibre_gl 0.28.'
        : null;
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
      terrainNote = switch (next) {
        MapStyleChoice.dark => 'Switched to Dark 2D map style.',
        MapStyleChoice.satellite => 'Switched to Satellite imagery.',
        _ => 'Switched to Muted (Positron) 2D map style.',
      };
    } else if (next == MapStyleChoice.satellite) {
      terrainNote = 'Satellite imagery © Esri.';
    } else if (next == MapStyleChoice.streets) {
      terrainNote = is3d
          ? '3D buildings use OpenStreetMap heights in the Liberty style.'
          : null;
    }
    notifyListeners();
  }

  void onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      suggestions = [_recentSuggestion()];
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
    _debounce = Timer(const Duration(milliseconds: 800), () async {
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

  PlaceSuggestion _recentSuggestion() {
    if (lastSearched case final recent?) {
      return recent;
    }
    return const PlaceSuggestion(
      label: DemoParkingPreview.title,
      subtitle: 'Last searched · Civil Lines, Raipur',
      latitude: DemoParkingPreview.latitude,
      longitude: DemoParkingPreview.longitude,
      source: PlaceSource.savedDemo,
    );
  }

  void showRecentSuggestions() {
    _debounce?.cancel();
    suggestions = [_recentSuggestion()];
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
    focus(place.latitude, place.longitude);
    await _store.write(
      SavedPlace(
        label: place.label,
        latitude: place.latitude,
        longitude: place.longitude,
      ),
    );
    if (location.fix != null) {
      unawaited(calculateRoute());
    }
  }

  Future<void> selectMapPoint(GeoPoint point) async {
    selectedPoint = point;
    selectedAddress = null;
    addressLoading = true;
    addressError = null;
    showDemoSheet = false;
    destination = point;
    notifyListeners();
    if (location.fix != null) {
      unawaited(calculateRoute());
    }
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
    focus(fix.latitude, fix.longitude, zoom: 16);
  }

  void noteUserGesture() {
    if (!navigating || !follow) return;
    follow = false;
    notifyListeners();
  }

  Future<void> calculateRoute() async {
    final target = destination;
    if (target == null) {
      routeError = 'Choose a destination on the map first.';
      route = null;
      notifyListeners();
      return;
    }
    final origin = location.fix ?? await location.requestFix();
    if (origin == null) {
      route = null;
      routeError =
          location.message ??
          'Current GPS location is unavailable, so no route was drawn.';
      notifyListeners();
      return;
    }
    routeLoading = true;
    routeError = null;
    notifyListeners();
    try {
      final plan = await _routing.route(
        origin: origin.point,
        destination: target,
        mode: travelMode,
      );
      route = plan;
      alternativeIndex = 0;
      final line = plan.alternatives.first.geometry;
      focus(
        target.latitude,
        target.longitude,
        zoom: 14,
        fit: [origin.point, ...line, target],
      );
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

  Future<void> startNavigation() async {
    if (route == null) {
      navMessage = 'Calculate a route before starting navigation.';
      notifyListeners();
      return;
    }
    if (location.fix == null) {
      final fix = await location.requestFix();
      if (fix == null) {
        navMessage = location.message ?? 'Navigation needs a GPS fix.';
        notifyListeners();
        return;
      }
    }
    navigating = true;
    follow = true;
    navMessage = null;
    await location.startTracking();
    notifyListeners();
  }

  Future<void> cancelNavigation() async {
    navigating = false;
    follow = false;
    navMessage = null;
    await location.stopTracking();
    notifyListeners();
  }

  void clearRoute() {
    route = null;
    routeError = null;
    alternativeIndex = 0;
    navigating = false;
    follow = false;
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
      final heading =
          fix.heading ??
          (_previousFix == null
              ? null
              : bearingDegrees(_previousFix!, fix.point));
      cameraLat = fix.latitude;
      cameraLng = fix.longitude;
      cameraZoom = 17;
      cameraTilt = is3d ? 58 : 45;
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
