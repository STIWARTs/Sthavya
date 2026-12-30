import 'dart:math' show Point;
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
  bool _carImageReady = false;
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
      _carImageReady = false;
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
      if (rawOrigin != null) {
        final snapped = snapToPolyline(rawOrigin, route.geometry);
        if (widget.session.navigating && snapped.distanceMeters <= 25) {
          snappedCarPoint = snapped.point;
          carOnRoad = true;
          if (snapped.segmentIndex + 1 < route.geometry.length) {
            snappedCarBearing = bearingDegrees(
              snapped.point,
              route.geometry[snapped.segmentIndex + 1],
            );
          }
        } else if (haversineMeters(rawOrigin, route.geometry.first) > 12) {
          // Draw a subtle connector from the user's exact off-road location
          // (e.g. unmapped residential lane) to the start of the mapped road.
          final connector = [
            LatLng(rawOrigin.latitude, rawOrigin.longitude),
            pts.first,
          ];
          await controller.addLine(
            LineOptions(
              geometry: connector,
              lineColor: '#FFFFFF',
              lineWidth: 6.5,
              lineOpacity: 0.75,
              lineJoin: 'round',
            ),
          );
          await controller.addLine(
            LineOptions(
              geometry: connector,
              lineColor: '#1D5FE0',
              lineWidth: 3.5,
              lineOpacity: 0.65,
              lineJoin: 'round',
            ),
          );
        }
      }

      // Connect route end to exact destination pin if OSRM snapped it slightly away.
      final dest = widget.session.destination;
      if (dest != null && haversineMeters(route.geometry.last, dest) > 12) {
        await controller.addLine(
          LineOptions(
            geometry: [pts.last, LatLng(dest.latitude, dest.longitude)],
            lineColor: '#1D5FE0',
            lineWidth: 3.0,
            lineOpacity: 0.6,
            lineJoin: 'round',
          ),
        );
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
      await _ensureCarImage(controller);
      if (!mounted || !_styleReady) return;
      final carBearing = (carOnRoad && snappedCarBearing != null)
          ? ((fix?.speedMps ?? 0) > 1.5 && fix?.heading != null
                ? fix!.heading!
                : snappedCarBearing)
          : (fix?.heading ?? widget.session.cameraBearing);
      await controller.addSymbol(
        SymbolOptions(
          geometry: LatLng(carPoint.latitude, carPoint.longitude),
          iconImage: _carImageReady ? 'sthavya-car' : null,
          iconSize: 1.25,
          iconRotate: carBearing,
          iconAnchor: 'center',
        ),
        {'id': 'user-car'},
      );
      if (!mounted || !_styleReady) return;
    } else if (fix != null) {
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

  Future<void> _ensureCarImage(MapLibreMapController controller) async {
    if (_carImageReady) return;
    try {
      final bytes = await _renderCarMarkerPng();
      await controller.addImage('sthavya-car', bytes);
      _carImageReady = true;
    } catch (_) {}
  }

  Future<Uint8List> _renderCarMarkerPng() async {
    const size = 112.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    // Soft elevated 3D ground shadow (offset slightly down-right for depth)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(31, 20, 52, 78),
        const Radius.circular(20),
      ),
      Paint()
        ..color = const Color(0x45000000)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
    );

    // Side mirrors
    final mirrorPaint = Paint()..color = const Color(0xFFB91C1C);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 38, 9, 6),
        const Radius.circular(3),
      ),
      mirrorPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(83, 38, 9, 6),
        const Radius.circular(3),
      ),
      mirrorPaint,
    );

    // Crisp white outer halo ring
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, 12, 60, 84),
        const Radius.circular(22),
      ),
      Paint()..color = Colors.white,
    );

    // Lower 3D skirt / dark red bevel base
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 16, 52, 76),
        const Radius.circular(18),
      ),
      Paint()..color = const Color(0xFF991B1B),
    );

    // Main sculpted red metallic body gradient
    final bodyRect = const Rect.fromLTWH(30, 15, 52, 72);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(17)),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(30, 15),
          const Offset(82, 87),
          const [
            Color(0xFFEF4444),
            Color(0xFFDC2626),
            Color(0xFFB91C1C),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Hood specular highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(39, 19, 34, 10),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0x38FFFFFF),
    );

    // Front dark tinted windshield
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 31, 42, 16),
        const Radius.circular(6),
      ),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(35, 31),
          const Offset(77, 47),
          const [Color(0xFF334155), Color(0xFF0F172A)],
        ),
    );

    // Windshield reflection streak
    canvas.drawLine(
      const Offset(40, 34),
      const Offset(54, 44),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Rear tinted window
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(37, 67, 38, 11),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Raised 3D roof panel
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(36, 46, 40, 22),
        const Radius.circular(8),
      ),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(36, 46),
          const Offset(76, 68),
          const [Color(0xFFF87171), Color(0xFFDC2626)],
        ),
    );

    // Roof glossy rim highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(39, 48, 34, 6),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0x33FFFFFF),
    );

    // Bright front headlights
    final lightPaint = Paint()..color = const Color(0xFFFEF08A);
    canvas.drawOval(const Rect.fromLTWH(35, 16, 8, 5), lightPaint);
    canvas.drawOval(const Rect.fromLTWH(69, 16, 8, 5), lightPaint);

    // Rear taillights
    final tailPaint = Paint()..color = const Color(0xFF7F1D1D);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 84, 9, 3),
        const Radius.circular(2),
      ),
      tailPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(68, 84, 9, 3),
        const Radius.circular(2),
      ),
      tailPaint,
    );

    final image = await recorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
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
        compassEnabled: false,
        attributionEnabled: true,
        attributionButtonMargins: const Point(8, 220),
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
          _carImageReady = false;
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
