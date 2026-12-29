import 'dart:math' show Point;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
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
    super.key,
  });

  final MapSession session;
  final List<MapPin> pins;
  final ValueChanged<String> onPinTap;
  final VoidCallback? onMapInteract;

  @override
  State<InteractiveMap> createState() => _InteractiveMapState();
}

class _InteractiveMapState extends State<InteractiveMap> {
  MapLibreMapController? _controller;
  bool _styleReady = false;
  bool _pinImageReady = false;
  int _syncGen = 0;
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
      _appliedStyle = style;
      _controller!.setStyle(style);
    }
    if (_appliedCamera != widget.session.cameraToken) _applyCamera();
    if (!_styleReady) return;
    final route = widget.session.activeRoute;
    final fix = widget.session.location.fix;
    final sig =
        '${widget.pins.map((pin) => '${pin.id}:${pin.selected}:${pin.label}').join('|')}#${route?.geometry.length}#${widget.session.selectedPoint}#${widget.session.destination}#${fix?.latitude},${fix?.longitude}';
    if (sig != _annotationSig) {
      _annotationSig = sig;
      _syncAnnotations();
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
          left: 44,
          top: 170,
          right: 68,
          bottom: 240,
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

  Future<void> _syncAnnotations() async {
    final controller = _controller;
    if (controller == null || !_styleReady) return;
    final gen = ++_syncGen;
    await controller.clearSymbols();
    await controller.clearLines();
    await controller.clearCircles();
    if (gen != _syncGen || !mounted) return;
    for (final pin in widget.pins) {
      await controller.addSymbol(
        SymbolOptions(
          geometry: LatLng(pin.latitude, pin.longitude),
          textField: pin.label,
          textSize: pin.selected ? 14 : 12,
          textColor: pin.selected
              ? '#FFFFFF'
              : (pin.demo ? '#079455' : '#175CD3'),
          textHaloColor: pin.selected
              ? (pin.demo ? '#079455' : '#175CD3')
              : '#FFFFFF',
          textHaloWidth: pin.selected ? 8 : 6,
        ),
        {'id': pin.id},
      );
      if (gen != _syncGen) return;
    }

    // Blue dot for user's live GPS location (Google Maps style).
    final fix = widget.session.location.fix;
    if (fix != null) {
      final userLatLng = LatLng(fix.latitude, fix.longitude);
      await controller.addCircle(
        CircleOptions(
          geometry: userLatLng,
          circleRadius: 18,
          circleColor: '#1A73E8',
          circleOpacity: 0.18,
          circleStrokeWidth: 0,
        ),
      );
      await controller.addCircle(
        CircleOptions(
          geometry: userLatLng,
          circleRadius: 7.5,
          circleColor: '#1A73E8',
          circleOpacity: 1.0,
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2.5,
        ),
      );
      if (gen != _syncGen) return;
    }

    // Prominent Google Maps-style teardrop pin for searched / held location.
    final selected = widget.session.selectedPoint ?? widget.session.destination;
    if (selected != null) {
      final targetLatLng = LatLng(selected.latitude, selected.longitude);
      await _ensurePinImage(controller);
      if (gen != _syncGen) return;
      await controller.addSymbol(
        SymbolOptions(
          geometry: targetLatLng,
          iconImage: _pinImageReady ? 'sthavya-pin' : null,
          iconSize: 1.0,
          iconAnchor: 'bottom',
          textField: widget.session.destinationLabel ?? 'Selected',
          textSize: 12,
          textOffset: const Offset(0, 0.9),
          textAnchor: 'top',
          textColor: '#B91C1C',
          textHaloColor: '#FFFFFF',
          textHaloWidth: 6,
        ),
        {'id': 'selected-point'},
      );
      if (gen != _syncGen) return;
    }

    final route = widget.session.activeRoute;
    if (route != null && route.geometry.length >= 2) {
      await controller.addLine(
        LineOptions(
          geometry: [
            for (final point in route.geometry)
              LatLng(point.latitude, point.longitude),
          ],
          lineColor: '#175CD3',
          lineWidth: 5,
          lineOpacity: 0.92,
        ),
      );
    } else if (fix != null && selected != null) {
      await controller.addLine(
        LineOptions(
          geometry: [
            LatLng(fix.latitude, fix.longitude),
            LatLng(selected.latitude, selected.longitude),
          ],
          lineColor: '#175CD3',
          lineWidth: 3,
          lineOpacity: 0.45,
        ),
      );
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
      widget.session.terrainNote = 'Terrain mesh is active for this style.';
    } catch (_) {
      widget.session.terrainNote = '3D buildings extrude where OpenStreetMap has height. Terrain mesh is not available on Android in maplibre_gl 0.28.';
    }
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

    canvas.drawPath(path, Paint()..color = const Color(0xFFEA4335));
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(const Offset(48, 36), 11, Paint()..color = Colors.white);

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
        myLocationEnabled: session.location.fix != null,
        locationSource: const ManualLocationSource(),
        myLocationRenderMode: MyLocationRenderMode.normal,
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
            if (id is String && id != 'selected-point') {
              widget.onPinTap(id);
            }
          });
        },
        onStyleLoadedCallback: () {
          _styleReady = true;
          _pinImageReady = false;
          _appliedStyle = session.styleUrl;
          _syncAnnotations();
          _applyTerrain();
          _pushLocation();
          if (_appliedCamera != session.cameraToken) _applyCamera();
        },
        onMapClick: (point, latLng) {
          widget.onMapInteract?.call();
        },
        onMapLongClick: (point, latLng) {
          widget.onMapInteract?.call();
          widget.session.selectMapPoint(
            GeoPoint(latLng.latitude, latLng.longitude),
          );
        },
        onCameraMoveStarted: (reason) {
          if (reason == CameraMoveReason.gesture) {
            widget.onMapInteract?.call();
            widget.session.noteUserGesture();
          }
        },
      ),
    );
  }
}

/// Top-right circular floating controls modeled after Google Maps:
/// Layers/Style, 2D/3D toggle, and Compass reset.
class MapTopRightControls extends StatelessWidget {
  const MapTopRightControls({required this.session, super.key});

  final MapSession session;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<String>(
          tooltip: 'Map style',
          initialValue: session.is3d ? '3d_street' : session.style.name,
          onSelected: (choice) {
            if (choice == '3d_street') {
              session.setStyle(MapStyleChoice.streets);
              if (!session.is3d) session.toggle3d();
              return;
            }
            if (choice == 'streets') {
              if (session.is3d) session.toggle3d();
              session.setStyle(MapStyleChoice.streets);
            } else if (choice == 'dark') {
              session.setStyle(MapStyleChoice.dark);
            } else if (choice == 'muted') {
              session.setStyle(MapStyleChoice.muted);
            } else if (choice == 'satellite') {
              session.setStyle(MapStyleChoice.satellite);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'streets',
              child: Text('Street View (Default)'),
            ),
            PopupMenuItem(value: '3d_street', child: Text('3D Street View')),
            PopupMenuItem(value: 'satellite', child: Text('Satellite')),
            PopupMenuItem(value: 'dark', child: Text('Dark (2D)')),
            PopupMenuItem(value: 'muted', child: Text('Muted (Positron)')),
          ],
          child: const _CircleControlFace(
            icon: LucideIcons.layers,
            foreground: SthavyaColors.text,
          ),
        ),
        const SizedBox(height: 10),
        _CircleControlButton(
          key: const Key('map-3d-toggle'),
          tooltip: session.is3d ? 'Switch to 2D view' : 'Switch to 3D view',
          icon: session.is3d ? LucideIcons.box : LucideIcons.map,
          label: session.is3d ? '3D' : '2D',
          active: session.is3d,
          onTap: session.toggle3d,
        ),
        const SizedBox(height: 10),
        _CircleControlButton(
          key: const Key('map-compass'),
          tooltip: 'Reset north',
          icon: LucideIcons.compass,
          onTap: () {
            session.focus(
              session.cameraLat,
              session.cameraLng,
              zoom: session.cameraZoom,
            );
          },
        ),
      ],
    );
  }
}

/// Bottom-right floating action cluster modeled after Google Maps:
/// My Location recenter button + primary blue Directions button.
class MapBottomRightControls extends StatelessWidget {
  const MapBottomRightControls({
    required this.session,
    required this.onDirectionsTap,
    super.key,
  });

  final MapSession session;
  final VoidCallback onDirectionsTap;

  @override
  Widget build(BuildContext context) {
    final following = session.follow && session.location.fix != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircleControlButton(
          key: const Key('map-zoom-in'),
          tooltip: 'Zoom in',
          icon: LucideIcons.plus,
          onTap: () => session.focus(
            session.cameraLat,
            session.cameraLng,
            zoom: (session.cameraZoom + 1).clamp(3, 19),
          ),
        ),
        const SizedBox(height: 8),
        _CircleControlButton(
          key: const Key('map-zoom-out'),
          tooltip: 'Zoom out',
          icon: LucideIcons.minus,
          onTap: () => session.focus(
            session.cameraLat,
            session.cameraLng,
            zoom: (session.cameraZoom - 1).clamp(3, 19),
          ),
        ),
        const SizedBox(height: 10),
        _RoundedControlButton(
          key: const Key('map-locate-button'),
          tooltip: 'Recenter on my location',
          icon: LucideIcons.locateFixed,
          background: SthavyaColors.surface,
          foreground: following ? SthavyaColors.primary : SthavyaColors.text,
          onTap: session.recenter,
        ),
        const SizedBox(height: 10),
        _RoundedControlButton(
          key: const Key('map-directions-fab'),
          tooltip: 'Directions',
          icon: LucideIcons.cornerUpRight,
          background: SthavyaColors.primary,
          foreground: Colors.white,
          onTap: onDirectionsTap,
        ),
      ],
    );
  }
}

class _CircleControlButton extends StatelessWidget {
  const _CircleControlButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.label,
    this.active = false,
    super.key,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final String? label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final background = active ? SthavyaColors.primary : SthavyaColors.surface;
    final foreground = active ? Colors.white : SthavyaColors.text;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        shape: CircleBorder(
          side: BorderSide(
            color: active ? SthavyaColors.primaryPressed : SthavyaColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: label == null ? 19 : 16, color: foreground),
                if (label != null)
                  Text(
                    label!,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                      height: 1.05,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleControlFace extends StatelessWidget {
  const _CircleControlFace({
    required this.icon,
    this.foreground = SthavyaColors.text,
  });

  final IconData icon;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: SthavyaColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: SthavyaColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, size: 19, color: foreground),
    );
  }
}

class _RoundedControlButton extends StatelessWidget {
  const _RoundedControlButton({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    super.key,
  });

  final String tooltip;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(icon, size: 22, color: foreground),
          ),
        ),
      ),
    );
  }
}
