import 'dart:math' show Point, cos, pi, sin;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';
import 'package:sthavya_mobile/features/map/map_runtime.dart';
import 'package:sthavya_mobile/features/map/map_session.dart';

class MapPin {
  const MapPin({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.selected,
    this.demo = false,
  });

  final String id;
  final double latitude;
  final double longitude;
  final String label;
  final bool selected;
  final bool demo;
}

class InteractiveMap extends StatefulWidget {
  const InteractiveMap({
    required this.session,
    required this.pins,
    required this.onPinTap,
    this.onMapInteract,
    this.onMapLongPress,
    super.key,
  });

  final MapSession session;
  final List<MapPin> pins;
  final ValueChanged<String> onPinTap;
  final VoidCallback? onMapInteract;
  final ValueChanged<GeoPoint>? onMapLongPress;

  @override
  State<InteractiveMap> createState() => _InteractiveMapState();
}

class _InteractiveMapState extends State<InteractiveMap> {
  MapLibreMapController? _controller;
  bool _styleReady = false;
  bool _pinImageReady = false;
  bool _car3dReady = false;
  final Set<String> _plateImages = <String>{};
  bool _syncRunning = false;
  bool _syncDirty = false;
  int _appliedCamera = -1;
  String? _appliedStyle;
  bool _was3d = false;
  String _annotationSig = '';

  @override
  void didUpdateWidget(covariant InteractiveMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!sthavyaNativeMapEnabled || _controller == null) return;
    final style = widget.session.styleUrl;
    if (_appliedStyle != null && _appliedStyle != style) {
      _styleReady = false;
      _pinImageReady = false;
      _car3dReady = false;
      _plateImages.clear();
      _appliedStyle = style;
      _controller!.setStyle(style);
    }
    if (_appliedCamera != widget.session.cameraToken) _applyCamera();
    if (!_styleReady) return;
    final route = widget.session.activeRoute;
    final fix = widget.session.location.fix;
    final routeKey = route == null
        ? 'none'
        : '${route.geometry.length}_${route.distanceMeters.round()}_${route.geometry.first.latitude.toStringAsFixed(5)}_${route.geometry.last.latitude.toStringAsFixed(5)}';
    final selectedPoint = widget.session.selectedPoint;
    final destPoint = widget.session.destination;
    final sig =
        '${widget.pins.map((pin) => '${pin.id}:${pin.selected}:${pin.label}').join('|')}#$routeKey#${widget.session.navigating}#${widget.session.cameraBearing.round()}#${selectedPoint?.toString()}#${destPoint?.toString()}#${fix?.latitude.toStringAsFixed(5)},${fix?.longitude.toStringAsFixed(5)}';
    if (sig != _annotationSig) {
      _annotationSig = sig;
      _requestSync();
    }
    _pushLocation();
    if (_was3d != widget.session.is3d) {
      _was3d = widget.session.is3d;
      _applyTerrain();
    }
  }

  Future<void> _applyCamera() async {
    final controller = _controller;
    if (controller == null) return;
    final camera = widget.session.camera;
    _appliedCamera = camera.token;
    if (camera.fitPoints.length >= 2) {
      var minLat = camera.fitPoints.first.latitude;
      var maxLat = minLat;
      var minLng = camera.fitPoints.first.longitude;
      var maxLng = minLng;
      for (final point in camera.fitPoints) {
        if (point.latitude < minLat) minLat = point.latitude;
        if (point.latitude > maxLat) maxLat = point.latitude;
        if (point.longitude < minLng) minLng = point.longitude;
        if (point.longitude > maxLng) maxLng = point.longitude;
      }
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          left: 48,
          top: 155,
          right: 68,
          bottom: 265,
        ),
      );
      if (camera.tilt > 0) {
        await controller.animateCamera(CameraUpdate.tiltTo(camera.tilt));
      }
      return;
    }
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(camera.latitude, camera.longitude),
          zoom: camera.zoom,
          tilt: camera.tilt,
          bearing: camera.bearing,
        ),
      ),
      duration: const Duration(milliseconds: 650),
    );
  }

  void _requestSync() {
    if (_syncRunning) {
      _syncDirty = true;
      return;
    }
    _drainSync();
  }

  Future<void> _drainSync() async {
    _syncRunning = true;
    try {
      do {
        _syncDirty = false;
        await _syncAnnotations();
      } while (_syncDirty && mounted && _styleReady);
    } finally {
      _syncRunning = false;
    }
  }

  Future<void> _syncAnnotations() async {
    final controller = _controller;
    if (controller == null || !_styleReady) return;
    await controller.clearSymbols();
    await controller.clearLines();
    await controller.clearCircles();
    if (!mounted || !_styleReady) return;
    try {
      await controller.setSymbolIconAllowOverlap(true);
      await controller.setSymbolIconIgnorePlacement(true);
    } catch (_) {}
    for (final pin in widget.pins) {
      final plateKey = 'plate_v2_${pin.label}_${pin.selected ? 'sel' : 'def'}';
      if (!_plateImages.contains(plateKey)) {
        final img = await renderPricePlateImage(
          label: pin.label,
          fill: pin.selected ? SthavyaPalette.kerb : SthavyaPalette.ink,
          textColor: pin.selected ? SthavyaPalette.ink : Colors.white,
          outline: pin.selected ? SthavyaPalette.ink : Colors.white,
          selected: pin.selected,
          pixelRatio: 2.0,
        );
        final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          await controller.addImage(plateKey, byteData.buffer.asUint8List());
          _plateImages.add(plateKey);
        }
      }
      if (!mounted || !_styleReady) return;
      await controller.addSymbol(
        SymbolOptions(
          geometry: LatLng(pin.latitude, pin.longitude),
          iconImage: _plateImages.contains(plateKey) ? plateKey : null,
          iconSize: pin.selected ? 1.12 : 1.0,
          iconAnchor: 'bottom',
        ),
        {'id': pin.id},
      );
      if (!mounted || !_styleReady) return;
    }

    // Draw route line FIRST so the car icon & pins always render cleanly ON TOP.
    final route = widget.session.activeRoute;
    final fix = widget.session.location.fix;
    GeoPoint? snappedCarPoint;
    double? snappedCarBearing;
    bool carOnRoad = false;

    if (route != null && route.geometry.length >= 2) {
      final pts = [
        for (final point in route.geometry)
          LatLng(point.latitude, point.longitude),
      ];

      final rawOrigin = fix?.point ?? widget.session.routeOrigin;
      if (rawOrigin != null && widget.session.navigating) {
        final snapped = snapToPolyline(rawOrigin, route.geometry);
        if (snapped.distanceMeters <= 25) {
          snappedCarPoint = snapped.point;
          carOnRoad = true;
          if (snapped.segmentIndex + 1 < route.geometry.length) {
            snappedCarBearing = bearingDegrees(
              snapped.point,
              route.geometry[snapped.segmentIndex + 1],
            );
          }
        }
      }

      // If the exact route origin sits on an unmapped residential lane
      // (strictly 25m..600m from the nearest OSM road), show a subtle thin
      // grey walk/drive guide to the mapped road start — never a city-wide shortcut.
      final routeOrigin = widget.session.routeOrigin;
      if (routeOrigin != null) {
        final snapGapM = haversineMeters(routeOrigin, route.geometry.first);
        if (snapGapM > 25 && snapGapM <= 600) {
          await controller.addLine(
            LineOptions(
              geometry: [
                LatLng(routeOrigin.latitude, routeOrigin.longitude),
                pts.first,
              ],
              lineColor: '#64748B',
              lineWidth: 3,
              lineOpacity: 0.72,
              lineJoin: 'round',
            ),
          );
          await controller.addCircle(
            CircleOptions(
              geometry: pts.first,
              circleRadius: 5,
              circleColor: '#FFFFFF',
              circleStrokeColor: '#64748B',
              circleStrokeWidth: 2,
            ),
          );
        }
      }

      // Crisp 9dp white casing behind 5.5dp route blue line with rounded joins.
      await controller.addLine(
        LineOptions(
          geometry: pts,
          lineColor: '#FFFFFF',
          lineWidth: 9,
          lineOpacity: 0.96,
          lineJoin: 'round',
        ),
      );
      await controller.addLine(
        LineOptions(
          geometry: pts,
          lineColor: '#1D5FE0',
          lineWidth: 5.5,
          lineOpacity: 1.0,
          lineJoin: 'round',
        ),
      );
      // Only draw origin dot when NOT navigating (car icon replaces it during nav).
      if (!widget.session.navigating) {
        await controller.addCircle(
          CircleOptions(
            geometry: pts.first,
            circleRadius: 6,
            circleColor: '#FFFFFF',
            circleStrokeColor: '#1D5FE0',
            circleStrokeWidth: 3,
          ),
        );
      }
      // Destination endpoint dot
      await controller.addCircle(
        CircleOptions(
          geometry: pts.last,
          circleRadius: 6,
          circleColor: '#1D5FE0',
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.5,
        ),
      );
    }

    // Selected search/dropped pin marker (shown when NOT navigating).
    final selected = widget.session.selectedPoint;
    if (!widget.session.navigating && selected != null) {
      await _ensurePinImage(controller);
      if (!mounted || !_styleReady) return;
      await controller.addSymbol(
        SymbolOptions(
          geometry: LatLng(selected.latitude, selected.longitude),
          iconImage: _pinImageReady ? 'sthavya-pin' : null,
          iconSize: 1.1,
          iconAnchor: 'bottom',
        ),
        {'id': 'selected-point'},
      );
      if (!mounted || !_styleReady) return;
    }

    // User marker: crisp directional Car icon during 3D navigation, or blue-white dot otherwise.
    final activeNavRoute = widget.session.activeRoute;
    final carPoint = widget.session.navigating
        ? (snappedCarPoint ??
              fix?.point ??
              widget.session.routeOrigin ??
              (activeNavRoute != null && activeNavRoute.geometry.isNotEmpty
                  ? activeNavRoute.geometry.first
                  : null))
        : null;

    if (widget.session.navigating && carPoint != null) {
      // Keep a glowing blue-white live GPS dot under the 3D car so the user's
      // position stays clearly visible even when zoomed out over unmapped lanes.
      final carLatLng = LatLng(carPoint.latitude, carPoint.longitude);
      await controller.addCircle(
        CircleOptions(
          geometry: carLatLng,
          circleRadius: carOnRoad ? 14 : 18,
          circleColor: '#1D5FE0',
          circleOpacity: carOnRoad ? 0.14 : 0.22,
          circleStrokeWidth: 0,
        ),
      );
      await controller.addCircle(
        CircleOptions(
          geometry: carLatLng,
          circleRadius: carOnRoad ? 6 : 8,
          circleColor: '#1D5FE0',
          circleOpacity: 1.0,
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.5,
        ),
      );
      final carBearing = (carOnRoad && snappedCarBearing != null)
          ? ((fix?.speedMps ?? 0) > 1.5 && fix?.heading != null
                ? fix!.heading!
                : snappedCarBearing)
          : (fix?.heading ?? widget.session.cameraBearing);
      await _sync3dCar(controller, carPoint, carBearing);
      if (!mounted || !_styleReady) return;
    } else {
      await _sync3dCar(controller, null, 0);
      if (fix != null) {
        final userLatLng = LatLng(fix.latitude, fix.longitude);
        await controller.addCircle(
          CircleOptions(
            geometry: userLatLng,
            circleRadius: 18,
            circleColor: '#1D5FE0',
            circleOpacity: 0.16,
            circleStrokeWidth: 0,
          ),
        );
        await controller.addCircle(
          CircleOptions(
            geometry: userLatLng,
            circleRadius: 7,
            circleColor: '#1D5FE0',
            circleOpacity: 1.0,
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: 3,
          ),
        );
        if (!mounted || !_styleReady) return;
      }
    }
  }

  Future<void> _pushLocation() async {
    final controller = _controller;
    final fix = widget.session.location.fix;
    if (controller == null || fix == null) return;
    try {
      await controller.updateManualLocation(
        ManualLocationUpdate(
          target: LatLng(fix.latitude, fix.longitude),
          horizontalAccuracy: fix.accuracyMeters,
          bearing: fix.heading,
          speed: fix.speedMps,
        ),
      );
    } catch (_) {}
  }

  Future<void> _applyTerrain() async {
    final controller = _controller;
    if (controller == null || !_styleReady) return;
    try {
      await controller.removeLayer('sthavya-hillshade');
    } catch (_) {}
    try {
      await controller.removeSource('sthavya-dem');
    } catch (_) {}
    try {
      await controller.setTerrain(null);
    } catch (_) {}
    if (!widget.session.is3d || MapConfig.terrainTileJsonUrl.isEmpty) return;
    try {
      await controller.addSource(
        'sthavya-dem',
        const RasterDemSourceProperties(
          url: MapConfig.terrainTileJsonUrl,
          encoding: 'terrarium',
          tileSize: 512,
        ),
      );
      await controller.addHillshadeLayer(
        'sthavya-dem',
        'sthavya-hillshade',
        const HillshadeLayerProperties(hillshadeExaggeration: 0.4),
        belowLayerId: 'building',
      );
    } catch (_) {}
    try {
      await controller.setTerrain(
        const TerrainProperties(source: 'sthavya-dem', exaggeration: 1.15),
      );
    } catch (_) {}
    widget.session.terrainNote = null;
  }

  Future<void> _sync3dCar(
    MapLibreMapController controller,
    GeoPoint? center,
    double bearingDeg,
  ) async {
    final geoJson = center == null
        ? const <String, Object>{'type': 'FeatureCollection', 'features': []}
        : _build3dCarGeoJson(center, bearingDeg);
    try {
      if (!_car3dReady) {
        try {
          await controller.removeLayer('sthavya-3d-car-layer');
        } catch (_) {}
        try {
          await controller.removeSource('sthavya-3d-car-src');
        } catch (_) {}
        await controller.addGeoJsonSource('sthavya-3d-car-src', geoJson);
        await controller.addFillExtrusionLayer(
          'sthavya-3d-car-src',
          'sthavya-3d-car-layer',
          const FillExtrusionLayerProperties(
            fillExtrusionColor: ['get', 'color'],
            fillExtrusionHeight: ['get', 'height'],
            fillExtrusionBase: ['get', 'base'],
            fillExtrusionOpacity: 0.98,
          ),
        );
        _car3dReady = true;
      } else {
        await controller.setGeoJsonSource('sthavya-3d-car-src', geoJson);
      }
    } catch (e) {
      debugPrint('sthavya 3d car layer error: $e');
      _car3dReady = false;
    }
  }

  Map<String, Object> _build3dCarGeoJson(GeoPoint center, double bearingDeg) {
    final rad = bearingDeg * pi / 180.0;
    final cosB = cos(rad);
    final sinB = sin(rad);
    final cosLat = cos(center.latitude * pi / 180.0).abs().clamp(0.1, 1.0);

    List<double> toLngLat(double rightM, double forwardM) {
      final eastM = rightM * cosB + forwardM * sinB;
      final northM = -rightM * sinB + forwardM * cosB;
      return [
        center.longitude + eastM / (111320.0 * cosLat),
        center.latitude + northM / 111320.0,
      ];
    }

    Map<String, Object> box({
      required double minX,
      required double maxX,
      required double minY,
      required double maxY,
      required double base,
      required double height,
      required String color,
    }) {
      return {
        'type': 'Feature',
        'properties': {'base': base, 'height': height, 'color': color},
        'geometry': {
          'type': 'Polygon',
          'coordinates': [
            [
              toLngLat(minX, minY),
              toLngLat(maxX, minY),
              toLngLat(maxX, maxY),
              toLngLat(minX, maxY),
              toLngLat(minX, minY),
            ],
          ],
        },
      };
    }

    // True 3D extruded red sedan (X width, Y length, Z height in meters).
    // Scaled ~2.4x real size so it reads crisply from the 3D chase camera at zoom 17.2.
    return {
      'type': 'FeatureCollection',
      'features': [
        // 4 dark wheels touching the road (Z: 0 -> 1.05m)
        box(minX: -2.45, maxX: -1.95, minY: 1.5, maxY: 3.1, base: 0.0, height: 1.05, color: '#0F172A'),
        box(minX: 1.95, maxX: 2.45, minY: 1.5, maxY: 3.1, base: 0.0, height: 1.05, color: '#0F172A'),
        box(minX: -2.45, maxX: -1.95, minY: -3.1, maxY: -1.5, base: 0.0, height: 1.05, color: '#0F172A'),
        box(minX: 1.95, maxX: 2.45, minY: -3.1, maxY: -1.5, base: 0.0, height: 1.05, color: '#0F172A'),
        // Lower dark-red bumper/skirt (Z: 0.4 -> 1.0m)
        box(minX: -2.18, maxX: 2.18, minY: -4.9, maxY: 4.9, base: 0.4, height: 1.0, color: '#991B1B'),
        // Main glossy red chassis/hood/trunk (Z: 0.9 -> 2.15m)
        box(minX: -2.25, maxX: 2.25, minY: -4.85, maxY: 4.85, base: 0.9, height: 2.15, color: '#DC2626'),
        // Dark tinted side mirrors (Z: 2.0 -> 2.45m)
        box(minX: -2.75, maxX: -2.15, minY: 0.8, maxY: 1.45, base: 2.0, height: 2.45, color: '#B91C1C'),
        box(minX: 2.15, maxX: 2.75, minY: 0.8, maxY: 1.45, base: 2.0, height: 2.45, color: '#B91C1C'),
        // Raised dark-tinted cabin / greenhouse (Z: 2.15 -> 3.45m)
        box(minX: -1.85, maxX: 1.85, minY: -2.85, maxY: 2.05, base: 2.15, height: 3.45, color: '#1E293B'),
        // Glossy red roof cap (Z: 3.42 -> 3.78m)
        box(minX: -1.78, maxX: 1.78, minY: -2.45, maxY: 1.55, base: 3.42, height: 3.78, color: '#EF4444'),
        // Bright front headlights (Z: 1.15 -> 1.75m)
        box(minX: -1.95, maxX: -1.05, minY: 4.65, maxY: 5.02, base: 1.15, height: 1.75, color: '#FEF08A'),
        box(minX: 1.05, maxX: 1.95, minY: 4.65, maxY: 5.02, base: 1.15, height: 1.75, color: '#FEF08A'),
        // Rear crimson taillights (Z: 1.25 -> 1.82m)
        box(minX: -1.95, maxX: -1.05, minY: -5.02, maxY: -4.65, base: 1.25, height: 1.82, color: '#7F1D1D'),
        box(minX: 1.05, maxX: 1.95, minY: -5.02, maxY: -4.65, base: 1.25, height: 1.82, color: '#7F1D1D'),
      ],
    };
  }

  Future<void> _ensurePinImage(MapLibreMapController controller) async {
    if (_pinImageReady) return;
    try {
      final bytes = await _renderTeardropPinPng();
      await controller.addImage('sthavya-pin', bytes);
      _pinImageReady = true;
    } catch (_) {}
  }

  Future<Uint8List> _renderTeardropPinPng() async {
    const size = 96.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    // Drop shadow
    canvas.drawOval(
      const Rect.fromLTWH(32, 82, 32, 10),
      Paint()..color = const Color(0x33000000),
    );

    // Teardrop path
    final path = Path()
      ..moveTo(48, 88)
      ..cubicTo(48, 88, 18, 56, 18, 36)
      ..arcToPoint(const Offset(78, 36), radius: const Radius.circular(30))
      ..cubicTo(78, 56, 48, 88, 48, 88)
      ..close();

    canvas.drawPath(path, Paint()..color = SthavyaPalette.ink);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(
      const Offset(48, 36),
      10,
      Paint()..color = SthavyaPalette.kerb,
    );

    final image = await recorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    if (!sthavyaNativeMapEnabled) {
      return const ColoredBox(
        color: Color(0xFFE8EEF9),
        child: Center(
          child: Text(
            'Vector map',
            style: TextStyle(color: SthavyaColors.textSecondary),
          ),
        ),
      );
    }
    final session = widget.session;
    final initial = session.camera;
    return Listener(
      onPointerSignal: (event) {
        if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
          final nextZoom = (session.cameraZoom - event.scrollDelta.dy / 220)
              .clamp(3.0, 19.0);
          session.focus(session.cameraLat, session.cameraLng, zoom: nextZoom);
        }
      },
      child: MapLibreMap(
        styleString: session.styleUrl,
        androidView: const AndroidMapView(
          surface: AndroidMapSurface.textureView,
        ),
        compassEnabled: false,
        attributionEnabled: true,
        attributionButtonPosition: AttributionButtonPosition.bottomLeft,
        attributionButtonMargins: const Point(12, 230),
        myLocationEnabled: false,
        trackCameraPosition: true,
        rotateGesturesEnabled: true,
        scrollGesturesEnabled: true,
        zoomGesturesEnabled: true,
        tiltGesturesEnabled: true,
        minMaxZoomPreference: const MinMaxZoomPreference(3, 20),
        initialCameraPosition: CameraPosition(
          target: LatLng(initial.latitude, initial.longitude),
          zoom: initial.zoom,
          tilt: initial.tilt,
          bearing: initial.bearing,
        ),
        onMapCreated: (controller) {
          _controller = controller;
          controller.onSymbolTapped.add((symbol) {
            final id = symbol.data?['id'];
            if (id is String && id != 'selected-point' && id != 'user-car') {
              widget.onPinTap(id);
            }
          });
        },
        onStyleLoadedCallback: () {
          _styleReady = true;
          _pinImageReady = false;
          _car3dReady = false;
          _plateImages.clear();
          _annotationSig = '';
          _appliedStyle = session.styleUrl;
          _requestSync();
          _applyTerrain();
          _pushLocation();
          if (_appliedCamera != session.cameraToken) _applyCamera();
        },
        onMapClick: (point, latLng) {
          widget.onMapInteract?.call();
        },
        onMapLongClick: (point, latLng) {
          widget.onMapInteract?.call();
          final geo = GeoPoint(latLng.latitude, latLng.longitude);
          if (widget.onMapLongPress != null) {
            widget.onMapLongPress!(geo);
          } else {
            widget.session.selectMapPoint(geo);
          }
        },
        onCameraMoveStarted: (reason) {
          if (reason == CameraMoveReason.gesture) {
            widget.onMapInteract?.call();
            widget.session.noteUserGesture();
          }
        },
        onCameraIdle: () {
          final pos = _controller?.cameraPosition;
          if (pos != null) {
            widget.session.syncCameraFromController(
              latitude: pos.target.latitude,
              longitude: pos.target.longitude,
              zoom: pos.zoom,
              bearing: pos.bearing,
              tilt: pos.tilt,
            );
          }
        },
      ),
    );
  }
}

/// Opens the Bay Markings Layers modal sheet (section 7.3):
/// Standard, 3D, Dark, Satellite with 88x88 style thumbnails.
Future<void> showMapLayersSheet(
  BuildContext context,
  MapSession session,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => _MapLayersSheetContent(session: session),
  );
}

class _MapLayersSheetContent extends StatefulWidget {
  const _MapLayersSheetContent({required this.session});

  final MapSession session;

  @override
  State<_MapLayersSheetContent> createState() => _MapLayersSheetContentState();
}

class _MapLayersSheetContentState extends State<_MapLayersSheetContent> {
  Future<void> _pick(String choice) async {
    final s = widget.session;
    if (choice == '3d') {
      s.setStyle(MapStyleChoice.streets);
      if (!s.is3d) s.toggle3d();
    } else if (choice == 'standard') {
      if (s.is3d) s.toggle3d();
      s.setStyle(MapStyleChoice.streets);
    } else if (choice == 'dark') {
      s.setStyle(MapStyleChoice.dark);
    } else if (choice == 'satellite') {
      if (s.is3d) s.toggle3d();
      s.setStyle(MapStyleChoice.satellite);
    } else if (choice == 'osm') {
      if (s.is3d) s.toggle3d();
      s.setStyle(MapStyleChoice.osm);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = widget.session;
    final current = s.is3d
        ? '3d'
        : switch (s.style) {
            MapStyleChoice.dark => 'dark',
            MapStyleChoice.satellite => 'satellite',
            MapStyleChoice.osm => 'osm',
            _ => 'standard',
          };

    final tiles = [
      (
        id: 'standard',
        label: 'Standard',
        bg: const Color(0xFFEEF0F5),
        road: Colors.white,
        block: const Color(0xFFD9DDE7),
        icon: LucideIcons.map,
        iconColor: SthavyaPalette.ink,
      ),
      (
        id: '3d',
        label: '3D',
        bg: const Color(0xFFEEF0F5),
        road: Colors.white,
        block: const Color(0xFFBFC7D8),
        icon: LucideIcons.box,
        iconColor: SthavyaPalette.ink,
      ),
      (
        id: 'dark',
        label: 'Dark',
        bg: const Color(0xFF101733),
        road: const Color(0xFF222C54),
        block: const Color(0xFF2F3A66),
        icon: LucideIcons.moon,
        iconColor: const Color(0xFFF1F4FC),
      ),
      (
        id: 'satellite',
        label: 'Satellite',
        bg: const Color(0xFF2E3A32),
        road: const Color(0xFF56685C),
        block: const Color(0xFF3E4E43),
        icon: LucideIcons.satellite,
        iconColor: Colors.white,
      ),
      (
        id: 'osm',
        label: 'Street (OSM)',
        bg: const Color(0xFFF2EFE9),
        road: const Color(0xFFFCD6A4),
        block: const Color(0xFFDDE7D0),
        icon: LucideIcons.mapPin,
        iconColor: const Color(0xFF2D6A4F),
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SthavyaSpace.screenX,
          0,
          SthavyaSpace.screenX,
          SthavyaSpace.s6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Map style',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: SthavyaSpace.s4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: SthavyaSpace.s3),
                    _LayerTile(
                      label: tiles[i].label,
                      selected: current == tiles[i].id,
                      outlineColor: isDark ? t.kerb : t.ink,
                      bg: tiles[i].bg,
                      road: tiles[i].road,
                      block: tiles[i].block,
                      icon: tiles[i].icon,
                      iconColor: tiles[i].iconColor,
                      onTap: () => _pick(tiles[i].id),
                    ),
                  ],
                ],
              ),
            ),
            if (current == '3d') ...[
              const SizedBox(height: SthavyaSpace.s4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Tilt map',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                value: s.cameraTilt > 0,
                onChanged: (tilted) {
                  s.cameraTilt = tilted ? 45 : 0;
                  s.cameraToken++;
                  s.focus(s.cameraLat, s.cameraLng, zoom: s.cameraZoom);
                  setState(() {});
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LayerTile extends StatelessWidget {
  const _LayerTile({
    required this.label,
    required this.selected,
    required this.outlineColor,
    required this.bg,
    required this.road,
    required this.block,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color outlineColor;
  final Color bg;
  final Color road;
  final Color block;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Semantics(
      selected: selected,
      button: true,
      label: '$label map style',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SthavyaRadius.surface),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(SthavyaRadius.surface),
                border: selected
                    ? Border.all(color: outlineColor, width: 3)
                    : Border.all(color: t.line, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 30,
                    child: Container(height: 8, color: road),
                  ),
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 26,
                    child: Container(width: 6, color: road),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      width: 22,
                      height: 16,
                      decoration: BoxDecoration(
                        color: block,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Center(child: Icon(icon, size: 22, color: iconColor)),
                  if (selected)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: outlineColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.check,
                          size: 12,
                          color: outlineColor == SthavyaPalette.kerb
                              ? SthavyaPalette.ink
                              : Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? t.ink : t.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top-right vertical stack (section 7.1): Layers + My location.
/// Compass appears only when bearing != 0.
class MapTopRightControls extends StatelessWidget {
  const MapTopRightControls({required this.session, super.key});

  final MapSession session;

  @override
  Widget build(BuildContext context) {
    final following = session.follow && session.location.fix != null;
    final rotated = session.cameraBearing.abs() > 1.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MapControlButton(
          key: const Key('map-layers-btn'),
          icon: LucideIcons.layers,
          tooltip: 'Map style',
          onTap: () => showMapLayersSheet(context, session),
        ),
        const SizedBox(height: 8),
        MapControlButton(
          key: const Key('map-zoom-in'),
          icon: LucideIcons.plus,
          tooltip: 'Zoom in',
          onTap: () => session.focus(
            session.cameraLat,
            session.cameraLng,
            zoom: (session.cameraZoom + 1).clamp(3, 19),
          ),
        ),
        const SizedBox(height: 8),
        MapControlButton(
          key: const Key('map-zoom-out'),
          icon: LucideIcons.minus,
          tooltip: 'Zoom out',
          onTap: () => session.focus(
            session.cameraLat,
            session.cameraLng,
            zoom: (session.cameraZoom - 1).clamp(3, 19),
          ),
        ),
        const SizedBox(height: 8),
        MapControlButton(
          key: const Key('map-locate-button'),
          icon: LucideIcons.locateFixed,
          tooltip: 'My location',
          active: following,
          onTap: session.recenter,
        ),
        if (rotated) ...[
          const SizedBox(height: 8),
          MapControlButton(
            key: const Key('map-compass'),
            icon: LucideIcons.compass,
            tooltip: 'Reset north',
            onTap: () => session.focus(
              session.cameraLat,
              session.cameraLng,
              zoom: session.cameraZoom,
            ),
          ),
        ],
      ],
    );
  }
}

/// Kept for compatibility; bottom-right controls are now consolidated in MapTopRightControls.
class MapBottomRightControls extends StatelessWidget {
  const MapBottomRightControls({
    required this.session,
    required this.onDirectionsTap,
    super.key,
  });

  final MapSession session;
  final VoidCallback onDirectionsTap;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
