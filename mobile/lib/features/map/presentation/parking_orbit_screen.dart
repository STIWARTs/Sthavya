import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';
import 'package:sthavya_mobile/features/map/map_runtime.dart';

enum _OrbitMode { photo360, map3d }

/// Circular 3D view around one parking coordinate, offering both a panoramic
/// DEMO bay photo viewer and a live MapLibre 3D building orbit.
class ParkingOrbitScreen extends StatefulWidget {
  const ParkingOrbitScreen({
    required this.title,
    required this.locality,
    required this.latitude,
    required this.longitude,
    this.priceLabel,
    this.isDemo = false,
    super.key,
  });

  final String title;
  final String locality;
  final double latitude;
  final double longitude;
  final String? priceLabel;
  final bool isDemo;

  @override
  State<ParkingOrbitScreen> createState() => _ParkingOrbitScreenState();
}

class _ParkingOrbitScreenState extends State<ParkingOrbitScreen> {
  static const _initialBearing = -18.0;
  static const _initialZoom = 17.2;
  static const _initialTilt = 64.0;
  static const _demoPhotoAsset = 'assets/images/demo_raipur_parking_360.jpg';

  _OrbitMode _mode = _OrbitMode.photo360;
  MapLibreMapController? _controller;
  Timer? _timer;
  double _bearing = _initialBearing;
  double _photoPan = 0.0; // -1.0 to 1.0 horizontal alignment
  double _photoDirection = 1.0;
  bool _paused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer == null) {
      _start(MediaQuery.disableAnimationsOf(context));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start(bool reducedMotion) {
    _timer?.cancel();
    if (reducedMotion || _paused) return;
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_paused || !mounted) return;
      if (_mode == _OrbitMode.photo360) {
        setState(() {
          _photoPan += 0.008 * _photoDirection;
          if (_photoPan >= 1.0) {
            _photoPan = 1.0;
            _photoDirection = -1.0;
          } else if (_photoPan <= -1.0) {
            _photoPan = -1.0;
            _photoDirection = 1.0;
          }
        });
        return;
      }
      if (!sthavyaNativeMapEnabled || _controller == null) return;
      final next = (_bearing + 0.5) % 360;
      _bearing = next;
      _controller!.moveCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(widget.latitude, widget.longitude),
            zoom: _initialZoom,
            tilt: _initialTilt,
            bearing: next,
          ),
        ),
      );
    });
  }

  void _resetView(bool reducedMotion) {
    setState(() {
      _bearing = _initialBearing;
      _photoPan = 0.0;
      _photoDirection = 1.0;
      _paused = false;
    });
    if (_mode == _OrbitMode.map3d) {
      _controller?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(widget.latitude, widget.longitude),
            zoom: _initialZoom,
            tilt: _initialTilt,
            bearing: _initialBearing,
          ),
        ),
        duration: const Duration(milliseconds: 450),
      );
    }
    _start(reducedMotion);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pinColor = widget.isDemo
        ? const Color(0xFF079455)
        : SthavyaColors.primary;
    return Scaffold(
      appBar: AppBar(title: const Text('3D circular bay view')),
      body: ListView(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        children: [
          Center(
            child: SegmentedButton<_OrbitMode>(
              key: const Key('orbit-mode-toggle'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: _OrbitMode.photo360,
                  icon: Icon(LucideIcons.image, size: 15),
                  label: Text('360° photo'),
                ),
                ButtonSegment(
                  value: _OrbitMode.map3d,
                  icon: Icon(LucideIcons.box, size: 15),
                  label: Text('3D map'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) {
                setState(() => _mode = selection.first);
                _start(reduced);
              },
            ),
          ),
          const SizedBox(height: SthavyaSpacing.lg),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: pinColor, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: pinColor.withValues(alpha: 0.2),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _mode == _OrbitMode.photo360
                            ? GestureDetector(
                                onHorizontalDragStart: (_) {
                                  if (!_paused) {
                                    setState(() => _paused = true);
                                    _timer?.cancel();
                                  }
                                },
                                onHorizontalDragUpdate: (details) {
                                  setState(() {
                                    _photoPan =
                                        (_photoPan - details.delta.dx / 180)
                                            .clamp(-1.0, 1.0);
                                  });
                                },
                                child: SizedBox.expand(
                                  child: Image.asset(
                                    _demoPhotoAsset,
                                    fit: BoxFit.cover,
                                    alignment: Alignment(_photoPan, 0),
                                    semanticLabel: 'DEMO panoramic view of covered parking bay in Raipur',
                                  ),
                                ),
                              )
                            : sthavyaNativeMapEnabled
                            ? MapLibreMap(
                                styleString: MapConfig.lightStyleUrl,
                                androidView: const AndroidMapView(
                                  surface: AndroidMapSurface.textureView,
                                ),
                                compassEnabled: false,
                                rotateGesturesEnabled: true,
                                tiltGesturesEnabled: true,
                                zoomGesturesEnabled: true,
                                scrollGesturesEnabled: true,
                                initialCameraPosition: CameraPosition(
                                  target: LatLng(
                                    widget.latitude,
                                    widget.longitude,
                                  ),
                                  zoom: _initialZoom,
                                  tilt: _initialTilt,
                                  bearing: _bearing,
                                ),
                                onMapCreated: (controller) =>
                                    _controller = controller,
                                onStyleLoadedCallback: () => _start(reduced),
                                onCameraMoveStarted: (reason) {
                                  if (reason == CameraMoveReason.gesture &&
                                      mounted) {
                                    setState(() => _paused = true);
                                    _timer?.cancel();
                                  }
                                },
                              )
                            : const ColoredBox(
                                color: Color(0xFFE8EEF9),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.box,
                                        size: 36,
                                        color: SthavyaColors.primary,
                                      ),
                                      SizedBox(height: 8),
                                      Text('3D orbit preview'),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ),
                    if (_mode == _OrbitMode.map3d)
                      IgnorePointer(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: pinColor.withValues(alpha: 0.16),
                            border: Border.all(color: pinColor, width: 2),
                          ),
                          child: Center(
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: pinColor,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(
                            SthavyaRadius.pill,
                          ),
                          border: Border.all(color: SthavyaColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _mode == _OrbitMode.photo360
                                  ? LucideIcons.moveHorizontal
                                  : LucideIcons.orbit,
                              size: 13,
                              color: pinColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _mode == _OrbitMode.photo360
                                  ? (_paused
                                        ? 'Drag to pan · DEMO'
                                        : '360° pan · DEMO')
                                  : (_paused
                                        ? 'Manual orbit'
                                        : '3D orbit · 64° tilt'),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: SthavyaSpacing.lg),
          SthavyaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.locality,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: SthavyaColors.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)}',
                  style: SthavyaTheme.tabular(
                    (Theme.of(context).textTheme.bodySmall ?? const TextStyle())
                        .copyWith(color: SthavyaColors.textMuted),
                  ),
                ),
                if (widget.priceLabel case final price?) ...[
                  const SizedBox(height: 8),
                  Text(
                    price,
                    style: SthavyaTheme.tabular(
                      (Theme.of(context).textTheme.titleMedium ??
                              const TextStyle())
                          .copyWith(
                            color: SthavyaColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
                const SizedBox(height: SthavyaSpacing.md),
                Text(
                  _mode == _OrbitMode.photo360
                      ? 'Synthetic DEMO panoramic image for visual preview only. Drag left or right to pan around the bay. Switch to "3D map" to orbit the real Raipur street buildings.'
                      : '3D circular view around this Raipur pin. Extruded buildings appear where OpenStreetMap has height data. Drag, pinch or twist to inspect.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: SthavyaColors.textSecondary),
                ),
                const SizedBox(height: SthavyaSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('orbit-toggle-pause'),
                        onPressed: () {
                          setState(() {
                            _paused = !_paused;
                            if (_paused) {
                              _timer?.cancel();
                            } else {
                              _start(reduced);
                            }
                          });
                        },
                        icon: Icon(
                          _paused ? LucideIcons.play : LucideIcons.pause,
                          size: 16,
                        ),
                        label: Text(_paused ? 'Resume' : 'Pause'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      key: const Key('orbit-reset-btn'),
                      onPressed: () => _resetView(reduced),
                      icon: const Icon(LucideIcons.rotateCcw, size: 16),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
