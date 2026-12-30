import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/features/map/data/geocoding_client.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/location_controller.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';
import 'package:sthavya_mobile/features/map/map_runtime.dart';

/// Result returned when an owner confirms a bay location on the map.
class PickedLocationResult {
  const PickedLocationResult({
    required this.latitude,
    required this.longitude,
    this.locality,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String? locality;
  final String? address;
}

/// Interactive MapLibre location picker for selecting a parking bay pin.
///
/// The pin stays fixed in the center while the owner pans/zooms the map
/// underneath, automatically reverse-geocoding the selected address.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    this.initialLatitude,
    this.initialLongitude,
    super.key,
  });

  final double? initialLatitude;
  final double? initialLongitude;

  static const double defaultLat = 21.2414;
  static const double defaultLng = 81.6487;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final GeocodingClient _geocoding = GeocodingClient();
  final LocationController _location = LocationController();

  MapLibreMapController? _mapController;
  late double _lat = widget.initialLatitude ?? LocationPickerScreen.defaultLat;
  late double _lng = widget.initialLongitude ?? LocationPickerScreen.defaultLng;
  String? _resolvedLabel;
  bool _resolving = false;
  bool _locatingGps = false;
  Timer? _debounce;
  int _resolveGen = 0;

  @override
  void initState() {
    super.initState();
    _scheduleReverseGeocode(_lat, _lng);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _geocoding.close();
    _location.dispose();
    super.dispose();
  }

  void _scheduleReverseGeocode(double lat, double lng) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(_reverseGeocode(lat, lng));
    });
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    final gen = ++_resolveGen;
    if (mounted) setState(() => _resolving = true);
    try {
      final addr = await _geocoding.reverse(GeoPoint(lat, lng));
      if (!mounted || gen != _resolveGen) return;
      setState(() {
        _resolvedLabel = addr;
        _resolving = false;
      });
    } catch (_) {
      if (!mounted || gen != _resolveGen) return;
      setState(() => _resolving = false);
    }
  }

  Future<void> _moveToGps() async {
    setState(() => _locatingGps = true);
    try {
      final fix = await _location.requestFix();
      if (!mounted) return;
      if (fix == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _location.message ?? 'Could not get your current GPS location.',
            ),
          ),
        );
        return;
      }
      setState(() {
        _lat = fix.latitude;
        _lng = fix.longitude;
      });
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(fix.latitude, fix.longitude), 17),
      );
      _scheduleReverseGeocode(fix.latitude, fix.longitude);
    } finally {
      if (mounted) setState(() => _locatingGps = false);
    }
  }

  void _confirm() {
    String? locality;
    final label = _resolvedLabel?.trim();
    if (label != null && label.isNotEmpty) {
      final parts = label
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length >= 2) {
        locality = parts.take(2).join(', ');
      } else if (parts.isNotEmpty) {
        locality = parts.first;
      }
    }
    Navigator.of(context).pop(
      PickedLocationResult(
        latitude: _lat,
        longitude: _lng,
        locality: locality,
        address: label,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final styleUrl = isDark
        ? MapConfig.darkStyleUrl
        : MapConfig.lightStyleUrl;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick bay location'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: sthavyaNativeMapEnabled
                ? MapLibreMap(
                    styleString: styleUrl,
                    initialCameraPosition: CameraPosition(
                      target: LatLng(_lat, _lng),
                      zoom: 16,
                    ),
                    compassEnabled: false,
                    trackCameraPosition: true,
                    onMapCreated: (controller) => _mapController = controller,
                    onCameraMove: (position) {
                      _lat = position.target.latitude;
                      _lng = position.target.longitude;
                    },
                    onCameraIdle: () {
                      final target = _mapController?.cameraPosition?.target;
                      if (target != null) {
                        _lat = target.latitude;
                        _lng = target.longitude;
                      }
                      if (mounted) setState(() {});
                      _scheduleReverseGeocode(_lat, _lng);
                    },
                  )
                : ColoredBox(
                    color: SthavyaColors.surfaceMuted,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(SthavyaSpace.s6),
                        child: Text(
                          'Map preview is unavailable in this environment. You can still confirm the default Raipur coordinates.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  ),
          ),
          // Fixed center crosshair pin
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 34),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SthavyaColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        LucideIcons.mapPin,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    Container(
                      width: 4,
                      height: 10,
                      decoration: BoxDecoration(
                        color: SthavyaColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Instruction pill at top
          Positioned(
            top: SthavyaSpace.s3,
            left: SthavyaSpace.s4,
            right: SthavyaSpace.s4,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(SthavyaRadius.pill),
                  border: Border.all(color: t.line),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  'Drag the map to place the pin at your bay entrance',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          // GPS button
          Positioned(
            right: SthavyaSpace.s4,
            bottom: 188,
            child: FloatingActionButton.small(
              heroTag: 'picker-gps',
              backgroundColor: t.surface,
              foregroundColor: SthavyaColors.primary,
              onPressed: _locatingGps ? null : _moveToGps,
              child: _locatingGps
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.locateFixed, size: 20),
            ),
          ),
          // Bottom confirmation card
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.all(SthavyaSpace.s3),
                padding: const EdgeInsets.all(SthavyaSpace.s4),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(SthavyaRadius.card),
                  border: Border.all(color: t.line),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: SthavyaColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            LucideIcons.mapPin,
                            size: 18,
                            color: SthavyaColors.primary,
                          ),
                        ),
                        const SizedBox(width: SthavyaSpace.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _resolving
                                    ? 'Finding address...'
                                    : (_resolvedLabel ?? 'Selected pin'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                                style: SthavyaTheme.tabular(
                                  Theme.of(context).textTheme.bodySmall ??
                                      const TextStyle(),
                                ).copyWith(color: t.inkMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SthavyaSpace.s3),
                    FilledButton.icon(
                      key: const Key('confirm-picked-location'),
                      onPressed: _confirm,
                      icon: const Icon(LucideIcons.check, size: 18),
                      label: const Text('Confirm location'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
