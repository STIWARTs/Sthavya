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
/// Features a live geocoding search bar, a blue-white current-location dot,
/// working GPS recenter button, and automatic reverse geocoding.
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
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  MapLibreMapController? _mapController;
  bool _styleReady = false;
  Circle? _userDotHalo;
  Circle? _userDotRing;
  Circle? _userDotCore;
  LocationFix? _userFix;

  late double _lat = widget.initialLatitude ?? LocationPickerScreen.defaultLat;
  late double _lng = widget.initialLongitude ?? LocationPickerScreen.defaultLng;
  String? _resolvedLabel;
  bool _resolving = false;
  bool _locatingGps = false;

  List<PlaceSuggestion> _suggestions = const [];
  bool _searching = false;
  String? _searchError;
  Timer? _reverseDebounce;
  Timer? _searchDebounce;
  int _resolveGen = 0;
  int _searchGen = 0;
  bool _ignoreNextIdle = false;

  @override
  void initState() {
    super.initState();
    _scheduleReverseGeocode(_lat, _lng);
    if (sthavyaNativeMapEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_fetchUserLocationSilently());
      });
    }
  }

  @override
  void dispose() {
    _reverseDebounce?.cancel();
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _geocoding.close();
    _location.dispose();
    super.dispose();
  }

  Future<void> _fetchUserLocationSilently() async {
    final fix = await _location.requestFix();
    if (!mounted || fix == null) return;
    _userFix = fix;
    await _drawUserDot();
  }

  Future<void> _drawUserDot() async {
    final controller = _mapController;
    final fix = _userFix;
    if (controller == null || !_styleReady || fix == null || !mounted) return;
    final target = LatLng(fix.latitude, fix.longitude);

    try {
      if (_userDotHalo != null) {
        await controller.updateCircle(
          _userDotHalo!,
          CircleOptions(geometry: target),
        );
        await controller.updateCircle(
          _userDotRing!,
          CircleOptions(geometry: target),
        );
        await controller.updateCircle(
          _userDotCore!,
          CircleOptions(geometry: target),
        );
      } else {
        _userDotHalo = await controller.addCircle(
          CircleOptions(
            geometry: target,
            circleRadius: 18,
            circleColor: '#2563EB',
            circleOpacity: 0.18,
          ),
        );
        _userDotRing = await controller.addCircle(
          CircleOptions(
            geometry: target,
            circleRadius: 9,
            circleColor: '#FFFFFF',
            circleOpacity: 1.0,
          ),
        );
        _userDotCore = await controller.addCircle(
          CircleOptions(
            geometry: target,
            circleRadius: 6.5,
            circleColor: '#2563EB',
            circleOpacity: 1.0,
          ),
        );
      }
    } catch (_) {
      // Ignore transient style reload races.
    }
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    final query = raw.trim();
    if (query.isEmpty) {
      setState(() {
        _suggestions = const [];
        _searching = false;
        _searchError = null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
    });

    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      final gen = ++_searchGen;
      try {
        final remote = await _geocoding.search(query);
        if (!mounted || gen != _searchGen) return;
        setState(() {
          _suggestions = remote;
          _searching = false;
          _searchError = remote.isEmpty ? 'No matching places found.' : null;
        });
      } catch (_) {
        if (!mounted || gen != _searchGen) return;
        setState(() {
          _searching = false;
          _searchError = 'Search unavailable right now. Check connection.';
        });
      }
    });
  }

  Future<void> _selectSuggestion(PlaceSuggestion place) async {
    _searchFocus.unfocus();
    setState(() {
      _searchController.text = place.label;
      _suggestions = const [];
      _searchError = null;
      _lat = place.latitude;
      _lng = place.longitude;
      _resolvedLabel = place.label;
      _resolving = false;
    });
    _ignoreNextIdle = true;
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(place.latitude, place.longitude), 16.5),
    );
  }

  void _scheduleReverseGeocode(double lat, double lng) {
    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(const Duration(milliseconds: 450), () {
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
    _searchFocus.unfocus();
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
            action: _location.status == LocationAccess.serviceDisabled
                ? SnackBarAction(
                    label: 'Settings',
                    onPressed: _location.openLocationSettings,
                  )
                : _location.status == LocationAccess.deniedForever
                ? SnackBarAction(
                    label: 'Settings',
                    onPressed: _location.openSettings,
                  )
                : null,
          ),
        );
        return;
      }
      _userFix = fix;
      setState(() {
        _lat = fix.latitude;
        _lng = fix.longitude;
      });
      await _drawUserDot();
      _ignoreNextIdle = true;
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
    final showSuggestions =
        _suggestions.isNotEmpty || _searching || _searchError != null;

    return Scaffold(
      // Prevent MapLibreGL surface resize blackouts when the search keyboard opens.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Pick bay location'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: sthavyaNativeMapEnabled
                ? GestureDetector(
                    onTap: () {
                      _searchFocus.unfocus();
                      if (_suggestions.isNotEmpty) {
                        setState(() => _suggestions = const []);
                      }
                    },
                    child: MapLibreMap(
                      styleString: styleUrl,
                      androidView: const AndroidMapView(
                        surface: AndroidMapSurface.textureView,
                      ),
                      initialCameraPosition: CameraPosition(
                        target: LatLng(_lat, _lng),
                        zoom: 16,
                      ),
                      compassEnabled: false,
                      trackCameraPosition: true,
                      onMapCreated: (controller) => _mapController = controller,
                      onStyleLoadedCallback: () {
                        _styleReady = true;
                        _userDotHalo = null;
                        _userDotRing = null;
                        _userDotCore = null;
                        unawaited(_drawUserDot());
                      },
                      onCameraMove: (position) {
                        _lat = position.target.latitude;
                        _lng = position.target.longitude;
                      },
                      onCameraIdle: () {
                        if (_ignoreNextIdle) {
                          _ignoreNextIdle = false;
                          return;
                        }
                        final target = _mapController?.cameraPosition?.target;
                        if (target != null) {
                          _lat = target.latitude;
                          _lng = target.longitude;
                        }
                        if (mounted) setState(() {});
                        _scheduleReverseGeocode(_lat, _lng);
                      },
                    ),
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
          // Floating live search bar + suggestions dropdown
          Positioned(
            top: SthavyaSpace.s3,
            left: SthavyaSpace.s3,
            right: SthavyaSpace.s3,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(SthavyaRadius.surface),
                  elevation: 4,
                  shadowColor: const Color(0x28000000),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(SthavyaRadius.surface),
                      border: Border.all(color: t.line),
                    ),
                    child: TextField(
                      key: const Key('picker-search-input'),
                      controller: _searchController,
                      focusNode: _searchFocus,
                      textInputAction: TextInputAction.search,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: 'Search area, landmark, or street...',
                        filled: false,
                        fillColor: Colors.transparent,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        prefixIcon: Icon(
                          LucideIcons.search,
                          size: 18,
                          color: t.inkMuted,
                        ),
                        suffixIcon: _searching
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  LucideIcons.x,
                                  size: 18,
                                  color: t.inkMuted,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _onSearchChanged('');
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                if (showSuggestions)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 240),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(SthavyaRadius.card),
                      border: Border.all(color: t.line),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: _searchError != null && _suggestions.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(SthavyaSpace.s4),
                            child: Text(
                              _searchError!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            itemCount: _suggestions.length,
                            separatorBuilder: (_, _) =>
                                Divider(height: 1, color: t.line),
                            itemBuilder: (context, index) {
                              final place = _suggestions[index];
                              return ListTile(
                                dense: true,
                                leading: const Icon(
                                  LucideIcons.mapPin,
                                  size: 16,
                                  color: SthavyaColors.primary,
                                ),
                                title: Text(
                                  place.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w500),
                                ),
                                subtitle:
                                    place.subtitle == null ||
                                        place.subtitle!.isEmpty
                                    ? null
                                    : Text(
                                        place.subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                onTap: () => unawaited(
                                  _selectSuggestion(place),
                                ),
                              );
                            },
                          ),
                  ),
              ],
            ),
          ),
          // GPS button
          Positioned(
            right: SthavyaSpace.s4,
            bottom: 188,
            child: FloatingActionButton.small(
              key: const Key('picker-gps-btn'),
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
