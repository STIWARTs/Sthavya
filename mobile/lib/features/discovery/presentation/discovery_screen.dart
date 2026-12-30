import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';
import 'package:sthavya_mobile/features/discovery/presentation/discovery_view_model.dart';
import 'package:sthavya_mobile/features/discovery/presentation/listing_detail_screen.dart';
import 'package:sthavya_mobile/features/map/domain/geo_models.dart';
import 'package:sthavya_mobile/features/map/location_controller.dart';
import 'package:sthavya_mobile/features/map/map_config.dart';
import 'package:sthavya_mobile/features/map/map_runtime.dart';
import 'package:sthavya_mobile/features/map/map_session.dart';
import 'package:sthavya_mobile/features/map/presentation/interactive_map.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({
    required this.fullName,
    required this.repository,
    this.bookingRepository,
    this.isOwner = false,
    this.onSwitchToOwner,
    this.errorBanner,
    this.noticeBanner,
    super.key,
  });

  final String fullName;
  final DiscoveryRepository repository;
  final BookingRepository? bookingRepository;
  final bool isOwner;
  final VoidCallback? onSwitchToOwner;
  final String? errorBanner;
  final String? noticeBanner;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  static const _vehicleOptions = {
    'TWO_WHEELER': 'Two-wheeler',
    'HATCHBACK': 'Hatchback',
    'SEDAN': 'Sedan',
    'SUV': 'SUV',
  };

  late final DiscoveryViewModel _viewModel;
  late final MapSession _mapSession;
  late final TextEditingController _searchController;
  final FocusNode _searchFocus = FocusNode();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  double _sheetSize = 0.30;
  bool _appliedSystemTheme = false;

  @override
  void initState() {
    super.initState();
    _viewModel = DiscoveryViewModel(widget.repository);
    _mapSession = MapSession();
    _searchController = TextEditingController(
      text: _viewModel.query.destinationLabel,
    );
    _sheetController.addListener(_onSheetResize);
    _searchFocus.addListener(_onSearchFocusChanged);
    if (sthavyaNativeMapEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapSession.location.requestFix();
        _runSearch();
      });
    }
  }

  void _onSearchFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_appliedSystemTheme) {
      _appliedSystemTheme = true;
      final isDark = Theme.of(context).brightness == Brightness.dark;
      if (isDark && _mapSession.style == MapStyleChoice.streets && !_mapSession.is3d) {
        _mapSession.setStyle(MapStyleChoice.dark);
      }
    }
  }

  void _onSheetResize() {
    if (!mounted || !_sheetController.isAttached) return;
    final s = _sheetController.size;
    if ((s - _sheetSize).abs() > 0.02) {
      setState(() => _sheetSize = s);
    }
  }

  @override
  void dispose() {
    _sheetController
      ..removeListener(_onSheetResize)
      ..dispose();
    _searchController.dispose();
    _searchFocus
      ..removeListener(_onSearchFocusChanged)
      ..dispose();
    _mapSession.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _collapseSheet() {
    if (_sheetController.isAttached && _sheetController.size > 0.16) {
      _sheetController.animateTo(
        0.14,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _expandSheet([double target = 0.55]) {
    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _viewModel,
        _mapSession,
        _mapSession.location,
      ]),
      builder: (context, _) {
        final query = _viewModel.query;
        if (_viewModel.isMapView) {
          return _buildMapExperience(context, query);
        }
        return _buildListView(context, query);
      },
    );
  }

  Widget _buildListView(BuildContext context, DiscoveryQuery query) {
    final t = SthavyaTokens.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          SthavyaSpace.screenX,
          SthavyaSpace.s4,
          SthavyaSpace.screenX,
          SthavyaSpace.s8,
        ),
        children: [
          if (widget.errorBanner case final msg?) ...[
            SthavyaNoticeBanner(message: msg, isError: true),
            const SizedBox(height: SthavyaSpace.s3),
          ],
          if (widget.noticeBanner case final msg?) ...[
            SthavyaNoticeBanner(message: msg),
            const SizedBox(height: SthavyaSpace.s3),
          ],
          _buildTripPill(context, query, floating: false),
          const SizedBox(height: SthavyaSpace.s4),
          if (_viewModel.hasSearched) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_viewModel.results.length} ${_viewModel.results.length == 1 ? 'bay' : 'bays'} near ${query.destinationLabel.replaceAll(', Raipur', '')}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  key: const Key('view-mode-toggle'),
                  onPressed: () => _viewModel.setMapView(true),
                  icon: Icon(LucideIcons.map, size: 18, color: t.route),
                  label: const Text('Map'),
                ),
              ],
            ),
            const SizedBox(height: SthavyaSpace.s3),
          ],
          if (_viewModel.isLoading)
            _loadingSkeleton()
          else if (_viewModel.errorMessage != null)
            SthavyaNoticeBanner(
              message: "Couldn't load bays. Check your connection and try again.",
              isError: true,
              action: TextButton(
                onPressed: _runSearch,
                child: const Text('Try again'),
              ),
            )
          else if (!_viewModel.hasSearched)
            SthavyaEmptyState(
              title: 'Where are you parking?',
              description: 'Pick a destination and time to find nearby bays.',
              actionLabel: 'Find parking',
              onAction: () => _openTripEditor(context),
            )
          else if (_viewModel.results.isEmpty)
            SthavyaEmptyState(
              title: 'No bays free for this time',
              description: 'Try a different time or a wider area.',
              actionLabel: 'Change time',
              onAction: () => _openTripEditor(context),
            )
          else
            ..._viewModel.results.map(
              (listing) => Padding(
                padding: const EdgeInsets.only(bottom: SthavyaSpace.s3),
                child: _ResultRowCard(
                  listing: listing,
                  onTap: () => _openDetail(listing),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapExperience(BuildContext context, DiscoveryQuery query) {
    final results = _viewModel.results;
    DiscoveryListing? selected;
    if (results.isNotEmpty) {
      selected = results.cast<DiscoveryListing?>().firstWhere(
        (listing) => listing!.id == _viewModel.selectedListingId,
        orElse: () => results.first,
      );
    }

    final pins = <MapPin>[
      for (final listing in results)
        MapPin(
          id: listing.id,
          latitude: listing.approxLat,
          longitude: listing.approxLng,
          label: listing.isAvailable
              ? formatRupees(listing.hourlyRatePaise)
              : 'Full',
          selected: listing.id == selected?.id && !_mapSession.showDemoSheet,
        ),
    ];

    final active = _mapSession.activeRoute;
    final screenH = MediaQuery.sizeOf(context).height;
    final sheetPx = (screenH * _sheetSize).clamp(0.0, screenH * 0.65);
    final showMapControls = _sheetSize < 0.45 && (screenH - sheetPx) > 400;

    return Stack(
      key: const Key('discovery-map-view'),
      children: [
        // Full-bleed map canvas
        Positioned.fill(
          child: InteractiveMap(
            session: _mapSession,
            pins: pins,
            onMapInteract: () {
              _searchFocus.unfocus();
              _mapSession.clearSuggestions();
              _collapseSheet();
            },
            onMapLongPress: _handleMapPinDrop,
            onPinTap: (id) {
              _searchFocus.unfocus();
              _mapSession.clearSuggestions();
              if (id == 'demo-civil-lines') {
                _mapSession.openDemoSheet();
                _expandSheet(0.42);
                return;
              }
              _mapSession.closeDemoSheet();
              _viewModel.selectListing(id);
              final tapped = results.cast<DiscoveryListing?>().firstWhere(
                (l) => l?.id == id,
                orElse: () => null,
              );
              if (tapped != null) {
                _mapSession.destination = GeoPoint(
                  tapped.approxLat,
                  tapped.approxLng,
                );
                _mapSession.destinationLabel = tapped.title;
                // Preserve current zoom when tapping a bay (no forced zoom-out).
                _mapSession.focus(
                  tapped.approxLat,
                  tapped.approxLng,
                  zoom: _mapSession.cameraZoom < 15.5
                      ? 15.5
                      : _mapSession.cameraZoom,
                );
              }
              _expandSheet(0.42);
            },
          ),
        ),

        // Top area: Turn-by-turn banner while navigating, or floating search pill + chips
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SthavyaSpace.s4,
                SthavyaSpace.s2,
                SthavyaSpace.s4,
                0,
              ),
              child: _mapSession.navigating && active != null
                  ? _buildNavigationBanner(context, active)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTripPill(context, query, floating: true),
                        _buildInlineSuggestions(context),
                      ],
                    ),
            ),
          ),
        ),

        // Right-hand controls riding above sheet, fading past half-snap
        Positioned(
          right: SthavyaSpace.s4,
          bottom: sheetPx + SthavyaSpace.s4,
          child: IgnorePointer(
            ignoring: !showMapControls,
            child: AnimatedOpacity(
              opacity: showMapControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 160),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MapTopRightControls(session: _mapSession),
                  if (!_mapSession.navigating && selected != null) ...[
                    const SizedBox(height: 10),
                    FloatingActionButton.small(
                      key: const Key('map-navigate-button'),
                      heroTag: 'map-navigate-fab',
                      tooltip: 'Navigate in 3D',
                      backgroundColor: SthavyaColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      onPressed: _mapSession.routeLoading
                          ? null
                          : () => _startNavToBay(query, selected!),
                      child: _mapSession.routeLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(LucideIcons.navigation, size: 20),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Single draggable bottom sheet
        _buildBottomSheet(context, query, selected, active),
      ],
    );
  }

  Future<void> _startNavToBay(
    DiscoveryQuery query,
    DiscoveryListing target,
  ) async {
    _searchFocus.unfocus();
    _mapSession.clearSuggestions();
    _mapSession.closeDemoSheet();
    _viewModel.selectListing(target.id);
    _mapSession.destination = GeoPoint(target.approxLat, target.approxLng);
    _mapSession.destinationLabel = target.title;
    _collapseSheet();
    await _mapSession.startNavigation(
      fallbackOrigin: GeoPoint(query.latitude, query.longitude),
    );
    if (!mounted) return;
    if (_mapSession.navMessage case final msg?) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }
  }

  Widget _buildNavigationBanner(
    BuildContext context,
    RouteAlternative active,
  ) {
    final fix = _mapSession.location.fix;
    final refPoint = fix?.point ?? active.geometry.first;
    final stepIdx = upcomingStepIndex(refPoint, active.steps);
    final step = active.steps.isNotEmpty ? active.steps[stepIdx] : null;
    final remainingM = fix != null &&
            _mapSession.destination != null &&
            haversineMeters(fix.point, _mapSession.destination!) <= 50000
        ? remainingPolylineMeters(fix.point, active.geometry)
        : active.distanceMeters;
    final remainingMins = ((remainingM / active.distanceMeters.clamp(1, double.infinity)) *
            active.durationSeconds /
            60)
        .round()
        .clamp(1, 999);

    IconData turnIcon = LucideIcons.arrowUp;
    final mod = (step?.modifier ?? '').toLowerCase();
    final type = (step?.type ?? '').toLowerCase();
    if (type == 'arrive') {
      turnIcon = LucideIcons.flag;
    } else if (mod.contains('left')) {
      turnIcon = LucideIcons.cornerUpLeft;
    } else if (mod.contains('right')) {
      turnIcon = LucideIcons.cornerUpRight;
    }

    final t = SthavyaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.line),
        boxShadow: SthavyaShadow.float,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: t.route,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(turnIcon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    step?.instruction ?? 'Follow the blue route',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: t.ink,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$remainingMins min · ${formatDistance(remainingM)} to ${_mapSession.destinationLabel ?? 'parking'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.bodySmall ??
                          const TextStyle(),
                    ).copyWith(color: t.inkSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleMapPinDrop(GeoPoint point) async {
    _searchFocus.unfocus();
    _mapSession.clearSuggestions();
    _mapSession.closeDemoSheet();
    _mapSession.selectedPoint = point;
    _mapSession.destination = point;
    _searchController.text = 'Finding address...';
    setState(() {});

    // Search parking around the exact dropped pin immediately.
    final fallbackLabel =
        'Pin (${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)})';
    _viewModel.selectPlace(fallbackLabel, point.latitude, point.longitude);
    _runSearch();
    _expandSheet(0.36);

    await _mapSession.selectMapPoint(point);
    if (!mounted) return;
    final resolved = _mapSession.selectedAddress?.trim();
    final finalLabel = (resolved != null && resolved.isNotEmpty)
        ? resolved
        : fallbackLabel;
    _searchController.text = finalLabel;
    _viewModel.selectPlace(finalLabel, point.latitude, point.longitude);
    setState(() {});
  }

  /// Standalone Google Maps-style search bar + detached floating filter chips.
  Widget _buildTripPill(
    BuildContext context,
    DiscoveryQuery query, {
    required bool floating,
  }) {
    final t = SthavyaTokens.of(context);
    final vehicleLabel = query.vehicleType == 'TWO_WHEELER'
        ? '2-wheeler'
        : '4-wheeler';
    final hasDest = _searchController.text.trim().isNotEmpty;
    final isFocused = _searchFocus.hasFocus;
    final picks = _nearestAndCheapest(query);

    final searchPill = Material(
      color: t.surface,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isFocused ? t.route : t.line,
            width: isFocused ? 1.5 : 1,
          ),
        ),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              // App logo replacing search icon
              const Padding(
                padding: EdgeInsets.only(left: 14, right: 10),
                child: SthavyaBrandMark(size: 24),
              ),
              Expanded(
                child: TextField(
                  key: const Key('driver-inline-search'),
                  controller: _searchController,
                  focusNode: _searchFocus,
                  textInputAction: TextInputAction.search,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: t.ink,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search area, mall, hospital...',
                    hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: t.inkMuted,
                      fontWeight: FontWeight.w400,
                    ),
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (value) {
                    setState(() {});
                    if (value.trim().isEmpty) {
                      _mapSession.clearSuggestions();
                    } else {
                      _mapSession.onSearchChanged(value);
                    }
                  },
                  onSubmitted: (value) {
                    if (_mapSession.suggestions.isNotEmpty) {
                      _selectInlinePlace(_mapSession.suggestions.first);
                    } else if (value.trim().isNotEmpty) {
                      _mapSession.onSearchChanged(value);
                    }
                  },
                ),
              ),
              if (_mapSession.suggestionsLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (hasDest)
                Semantics(
                  button: true,
                  label: 'Clear destination',
                  child: IconButton(
                    tooltip: 'Clear',
                    icon: Icon(LucideIcons.x, size: 18, color: t.inkSoft),
                    onPressed: () {
                      _searchController.clear();
                      _mapSession.clearSuggestions();
                      _mapSession.clearPinnedLocation();
                      setState(() {});
                    },
                  ),
                )
              else
                Semantics(
                  button: true,
                  label: 'Voice search',
                  child: IconButton(
                    key: const Key('driver-mic-button'),
                    tooltip: 'Voice search',
                    icon: Icon(LucideIcons.mic, size: 19, color: t.inkSoft),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Voice search is coming soon — type a place or long-press the map to drop a pin.',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              Container(width: 1, height: 22, color: t.line),
              // Filter button placed right of mic / clear
              Semantics(
                button: true,
                label: 'Filters',
                child: SizedBox(
                  width: 46,
                  height: 52,
                  child: InkWell(
                    key: const Key('driver-filter-button'),
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(28),
                    ),
                    onTap: () => _openTripEditor(context),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          LucideIcons.slidersHorizontal,
                          size: 18,
                          color: t.ink,
                        ),
                        if (query.activeFilterCount > 0)
                          Positioned(
                            top: 13,
                            right: 11,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: t.kerb,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final wrappedPill = floating
        ? DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: SthavyaShadow.float,
            ),
            child: searchPill,
          )
        : searchPill;

    final chips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _FloatingMapChip(
            icon: LucideIcons.clock,
            label: formatIstWindow(query.startAt, query.endAt),
            onTap: () => _openTripEditor(context),
          ),
          const SizedBox(width: 8),
          _FloatingMapChip(
            key: const Key('discovery-vehicle'),
            icon: query.vehicleType == 'TWO_WHEELER'
                ? LucideIcons.bike
                : LucideIcons.car,
            label: vehicleLabel,
            onTap: () => _openTripEditor(context),
          ),
          const SizedBox(width: 8),
          _FloatingMapChip(
            icon: LucideIcons.umbrella,
            label: 'Covered',
            selected: query.parkingType == 'COVERED',
            onTap: () {
              final next = query.parkingType == 'COVERED' ? null : 'COVERED';
              _viewModel.updateFilters(parkingType: () => next);
              _runSearch();
            },
          ),
          if (picks != null) ...[
            const SizedBox(width: 8),
            _FloatingMapChip(
              icon: LucideIcons.navigation,
              label: 'Nearest · ${formatRupees(picks.nearest.hourlyRatePaise)}',
              accent: SthavyaColors.success,
              onTap: () => _jumpToListing(picks.nearest),
            ),
            const SizedBox(width: 8),
            _FloatingMapChip(
              icon: LucideIcons.badgeIndianRupee,
              label:
                  'Cheapest · ${formatRupees(picks.cheapest.hourlyRatePaise)}',
              accent: SthavyaColors.primary,
              onTap: () => _jumpToListing(picks.cheapest),
            ),
          ],
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        wrappedPill,
        if (!isFocused) ...[
          const SizedBox(height: 8),
          chips,
        ],
      ],
    );
  }

  ({GeoPoint point, bool isGps}) _referenceOrigin(DiscoveryQuery query) {
    final queryPoint = GeoPoint(query.latitude, query.longitude);
    final hasExplicitSearch = _searchController.text.trim().isNotEmpty;
    if (hasExplicitSearch) {
      return (point: queryPoint, isGps: false);
    }
    final fix = _mapSession.location.fix;
    if (fix != null && haversineMeters(fix.point, queryPoint) <= 50000) {
      return (point: fix.point, isGps: true);
    }
    return (point: queryPoint, isGps: false);
  }

  ({
    DiscoveryListing nearest,
    double nearestDistM,
    DiscoveryListing cheapest,
    double cheapestDistM,
    bool isGps,
  })?
  _nearestAndCheapest(DiscoveryQuery query) {
    final results = _viewModel.results;
    if (results.isEmpty) return null;
    final availablePool = results.where((l) => l.isAvailable).toList();
    final pool = availablePool.isNotEmpty ? availablePool : results;
    final ref = _referenceOrigin(query);
    final origin = ref.point;
    var nearest = pool.first;
    var nearestDist = haversineMeters(
      origin,
      GeoPoint(nearest.approxLat, nearest.approxLng),
    );
    var cheapest = pool.first;
    var cheapestDist = nearestDist;
    for (final candidate in pool.skip(1)) {
      final d = haversineMeters(
        origin,
        GeoPoint(candidate.approxLat, candidate.approxLng),
      );
      if (d < nearestDist) {
        nearest = candidate;
        nearestDist = d;
      }
      if (candidate.hourlyRatePaise < cheapest.hourlyRatePaise ||
          (candidate.hourlyRatePaise == cheapest.hourlyRatePaise &&
              d < cheapestDist)) {
        cheapest = candidate;
        cheapestDist = d;
      }
    }
    return (
      nearest: nearest,
      nearestDistM: nearestDist,
      cheapest: cheapest,
      cheapestDistM: cheapestDist,
      isGps: ref.isGps,
    );
  }

  void _jumpToListing(DiscoveryListing listing) {
    _searchFocus.unfocus();
    _mapSession.clearSuggestions();
    _mapSession.closeDemoSheet();
    _viewModel.selectListing(listing.id);
    _mapSession.destination = GeoPoint(listing.approxLat, listing.approxLng);
    _mapSession.destinationLabel = listing.title;
    _mapSession.focus(
      listing.approxLat,
      listing.approxLng,
      zoom: _mapSession.cameraZoom < 15.5 ? 15.5 : _mapSession.cameraZoom,
    );
    _expandSheet(0.42);
    setState(() {});
  }

  Widget _buildInlineSuggestions(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final isFocused = _searchFocus.hasFocus;
    final typed = _searchController.text.trim().toLowerCase();
    final suggestions = _mapSession.suggestions;
    if (!isFocused && suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final query = _viewModel.query;
    final picks = _nearestAndCheapest(query);
    final origin = _referenceOrigin(query).point;
    final matchingBays = typed.isEmpty
        ? const <DiscoveryListing>[]
        : _viewModel.results
              .where(
                (l) =>
                    l.title.toLowerCase().contains(typed) ||
                    l.locality.toLowerCase().contains(typed),
              )
              .take(3)
              .toList();

    return Container(
      margin: const EdgeInsets.only(top: 6),
      constraints: const BoxConstraints(maxHeight: 340),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(SthavyaRadius.card),
        border: Border.all(color: t.line),
        boxShadow: SthavyaShadow.float,
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Direct Nearest & Cheapest quick picks
            if (picks != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickPickCard(
                        icon: LucideIcons.navigation,
                        badge: 'Nearest',
                        title: formatRupees(picks.nearest.hourlyRatePaise),
                        subtitle:
                            '${formatDistance(picks.nearestDistM)} · ${picks.nearest.locality.replaceAll(', Raipur', '')}',
                        accent: SthavyaColors.success,
                        accentSoft: SthavyaColors.successSoft,
                        onTap: () => _jumpToListing(picks.nearest),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickPickCard(
                        icon: LucideIcons.badgeIndianRupee,
                        badge: 'Cheapest',
                        title: formatRupees(picks.cheapest.hourlyRatePaise),
                        subtitle:
                            '${formatDistance(picks.cheapestDistM)} · ${picks.cheapest.locality.replaceAll(', Raipur', '')}',
                        accent: SthavyaColors.primary,
                        accentSoft: SthavyaColors.primarySoft,
                        onTap: () => _jumpToListing(picks.cheapest),
                      ),
                    ),
                  ],
                ),
              ),
            if (matchingBays.isNotEmpty) ...[
              Divider(height: 1, color: t.line),
              for (final bay in matchingBays)
                ListTile(
                  dense: true,
                  leading: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: SthavyaColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      LucideIcons.parkingSquare,
                      size: 16,
                      color: SthavyaColors.primary,
                    ),
                  ),
                  title: Text(
                    bay.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: t.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${formatRupees(bay.hourlyRatePaise)}/hr · ${formatDistance(haversineMeters(origin, GeoPoint(bay.approxLat, bay.approxLng)))}',
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.bodySmall ??
                          const TextStyle(),
                    ),
                  ),
                  onTap: () => _jumpToListing(bay),
                ),
            ],
            if (suggestions.isNotEmpty) ...[
              Divider(height: 1, color: t.line),
              for (var i = 0; i < suggestions.length; i++) ...[
                if (i > 0) Divider(height: 1, color: t.line),
                ListTile(
                  dense: true,
                  leading: const Icon(
                    LucideIcons.mapPin,
                    size: 16,
                    color: SthavyaColors.primary,
                  ),
                  title: Text(
                    suggestions[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: t.ink,
                    ),
                  ),
                  subtitle:
                      suggestions[i].subtitle == null ||
                          suggestions[i].subtitle!.isEmpty
                      ? null
                      : Text(
                          suggestions[i].subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                  onTap: () => _selectInlinePlace(suggestions[i]),
                ),
              ],
            ] else if (typed.isEmpty) ...[
              Divider(height: 1, color: t.line),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Text(
                  'Popular spots in Raipur',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: t.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final spot in const [
                      ('AIIMS Raipur', 21.2562, 81.5795),
                      ('Magneto Mall', 21.2426, 81.6828),
                      ('Raipur Junction', 21.2569, 81.6299),
                      ('Pandri Market', 21.2584, 81.6512),
                      ('Telibandha', 21.2398, 81.6625),
                    ])
                      ActionChip(
                        avatar: Icon(
                          LucideIcons.mapPin,
                          size: 13,
                          color: t.inkSoft,
                        ),
                        label: Text(spot.$1),
                        onPressed: () => _selectInlinePlace(
                          PlaceSuggestion(
                            label: spot.$1,
                            subtitle: 'Raipur',
                            latitude: spot.$2,
                            longitude: spot.$3,
                            source: PlaceSource.savedDemo,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ] else if (_mapSession.suggestionsError != null) ...[
              Divider(height: 1, color: t.line),
              Padding(
                padding: const EdgeInsets.all(SthavyaSpace.s4),
                child: Text(
                  _mapSession.suggestionsError!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _selectInlinePlace(PlaceSuggestion place) {
    _searchFocus.unfocus();
    _searchController.text = place.label;
    _viewModel.selectPlace(place.label, place.latitude, place.longitude);
    _mapSession.selectSuggestion(place);
    _runSearch();
    _expandSheet(0.36);
    setState(() {});
  }

  Widget _buildBottomSheet(
    BuildContext context,
    DiscoveryQuery query,
    DiscoveryListing? selected,
    RouteAlternative? activeRoute,
  ) {
    final t = SthavyaTokens.of(context);
    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: 0.30,
      minChildSize: 0.14,
      maxChildSize: 0.88,
      snap: true,
      snapSizes: const [0.14, 0.30, 0.55, 0.88],
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(SthavyaRadius.sheet),
            ),
            boxShadow: SthavyaShadow.float,
          ),
          child: Material(
            color: t.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SthavyaRadius.sheet),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(
                SthavyaSpace.screenX,
                0,
                SthavyaSpace.screenX,
                SthavyaSpace.s8,
              ),
              children: [
                // Drag handle
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    final next = _sheetSize > 0.5 ? 0.14 : 0.55;
                    _expandSheet(next);
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 14),
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: t.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_mapSession.location.status ==
                        LocationAccess.serviceDisabled ||
                    _mapSession.location.status ==
                        LocationAccess.deniedForever) ...[
                  SthavyaNoticeBanner(
                    message:
                        'Location is off. Search for a place or turn it on in Settings.',
                    action: TextButton(
                      onPressed: _mapSession.location.status ==
                              LocationAccess.deniedForever
                          ? _mapSession.location.openSettings
                          : _mapSession.location.openLocationSettings,
                      child: const Text('Open Settings'),
                    ),
                  ),
                  const SizedBox(height: SthavyaSpace.s3),
                ],
                if (_mapSession.routeLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: SthavyaSpace.s3),
                    child: LinearProgressIndicator(),
                  ),
                if (activeRoute != null) ...[
                  _buildRouteSheetContent(context, activeRoute),
                  const SizedBox(height: SthavyaSpace.s4),
                  Divider(height: 1, color: t.line),
                  const SizedBox(height: SthavyaSpace.s4),
                ],
                _buildSheetBody(context, query, selected),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRouteSheetContent(
    BuildContext context,
    RouteAlternative active,
  ) {
    final t = SthavyaTokens.of(context);
    final minutes = (active.durationSeconds / 60).round().clamp(1, 999);
    return Row(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$minutes min', style: sthavyaPrice(t.ink, size: 22)),
              const SizedBox(width: SthavyaSpace.s2),
              Text(
                formatDistance(active.distanceMeters),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: t.inkSoft,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton(
          onPressed: _mapSession.clearRoute,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: const Text('End route'),
        ),
      ],
    );
  }

  Widget _buildSheetBody(
    BuildContext context,
    DiscoveryQuery query,
    DiscoveryListing? selected,
  ) {
    if (_viewModel.isLoading) {
      return _loadingSkeleton();
    }
    if (_viewModel.errorMessage != null) {
      return SthavyaNoticeBanner(
        message: "Couldn't load bays. Check your connection and try again.",
        isError: true,
        action: TextButton(
          onPressed: _runSearch,
          child: const Text('Try again'),
        ),
      );
    }
    if (_viewModel.hasSearched &&
        _viewModel.results.isEmpty &&
        !_mapSession.showDemoSheet) {
      return SthavyaEmptyState(
        title: 'No bays free for this time',
        description: 'Try a different time or a wider area.',
        actionLabel: 'Change time',
        onAction: () => _openTripEditor(context),
      );
    }

    // Selected confirmed bay from search results
    if (!_mapSession.showDemoSheet && _viewModel.hasSearched && selected != null) {
      final ref = _referenceOrigin(query);
      final selectedOrigin = ref.point;
      final distM = haversineMeters(
        selectedOrigin,
        GeoPoint(selected.approxLat, selected.approxLng),
      );

      final picks = _nearestAndCheapest(query);
      final nearest = picks?.nearest ?? selected;
      final nearestDistM = picks?.nearestDistM ?? distM;
      final cheapest = picks?.cheapest ?? selected;
      final cheapestDistM = picks?.cheapestDistM ?? distM;

      final priceDiffPaise = selected.hourlyRatePaise - nearest.hourlyRatePaise;
      final isNearest = selected.id == nearest.id;
      final diffRupees = (priceDiffPaise.abs() / 100).round();
      final originLabel = ref.isGps ? 'from you' : 'from selected location';
      final comparisonText = isNearest
          ? 'Nearest parking (${formatDistance(distM)} $originLabel)'
          : priceDiffPaise == 0
          ? '${formatDistance(distM)} $originLabel · Same price as nearest (${formatDistance(nearestDistM)})'
          : priceDiffPaise > 0
          ? '${formatDistance(distM)} $originLabel · +₹$diffRupees/hr vs nearest (${formatDistance(nearestDistM)})'
          : '${formatDistance(distM)} $originLabel · ₹$diffRupees/hr cheaper than nearest (${formatDistance(nearestDistM)})';

      final durationLabel = formatDurationLabel(query.startAt, query.endAt);
      final freeAtText = selected.occupiedUntil != null
          ? formatIstClock(selected.occupiedUntil!)
          : null;
      final t = SthavyaTokens.of(context);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_viewModel.results.length} ${_viewModel.results.length == 1 ? 'bay' : 'bays'} near ${query.destinationLabel.replaceAll(', Raipur', '')}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                key: const Key('view-mode-toggle'),
                onPressed: () => _viewModel.setMapView(false),
                child: const Text('List'),
              ),
            ],
          ),
          if (!selected.isAvailable) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.clock,
                    size: 14,
                    color: Color(0xFF991B1B),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      freeAtText != null
                          ? 'Already occupied · Free at $freeAtText'
                          : 'Already occupied for this time',
                      style: SthavyaTheme.tabular(
                        Theme.of(context).textTheme.bodySmall ??
                            const TextStyle(),
                      ).copyWith(
                        color: const Color(0xFF991B1B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(
                    LucideIcons.navigation,
                    size: 13,
                    color: SthavyaColors.success,
                  ),
                  label: Text(
                    'Nearest · ${formatRupees(nearest.hourlyRatePaise)} · ${formatDistance(nearestDistM)}',
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.labelMedium ??
                          const TextStyle(),
                    ),
                  ),
                  backgroundColor: selected.id == nearest.id
                      ? SthavyaColors.successSoft
                      : null,
                  onPressed: () => _jumpToListing(nearest),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(
                    LucideIcons.badgeIndianRupee,
                    size: 13,
                    color: SthavyaColors.primary,
                  ),
                  label: Text(
                    'Cheapest · ${formatRupees(cheapest.hourlyRatePaise)} · ${formatDistance(cheapestDistM)}',
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.labelMedium ??
                          const TextStyle(),
                    ),
                  ),
                  backgroundColor: selected.id == cheapest.id
                      ? SthavyaColors.primarySoft
                      : null,
                  onPressed: () => _jumpToListing(cheapest),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: isNearest || priceDiffPaise < 0
                  ? SthavyaColors.successSoft
                  : SthavyaColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  isNearest
                      ? LucideIcons.navigation
                      : priceDiffPaise < 0
                      ? LucideIcons.trendingDown
                      : LucideIcons.info,
                  size: 14,
                  color: isNearest || priceDiffPaise < 0
                      ? SthavyaColors.success
                      : SthavyaColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    comparisonText,
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.bodySmall ??
                          const TextStyle(),
                    ).copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SthavyaSpace.s3),
          _buildSingleScrollListing(
            context,
            key: Key('discovery-result-${selected.id}'),
            title: selected.title,
            area: selected.locality,
            parkingTypeLabel:
                selected.parkingType == 'COVERED' ? 'Covered' : 'Open',
            vehicleLabel: selected.vehicleTypes.isNotEmpty
                ? (_vehicleOptions[selected.vehicleTypes.first] ??
                    selected.vehicleTypes.first)
                : 'Sedan',
            hourlyRatePaise: selected.hourlyRatePaise,
            totalQuotePaise: selected.quoteAmountPaise,
            durationLabel: durationLabel,
            distanceMeters: distM,
            isDemo: selected.isDemo,
            isConfirmedAvailable: true,
            query: query,
            photoUrls: selected.photos
                .map((p) => p.storagePath)
                .where((p) => p.startsWith('http'))
                .toList(),
            onPrimaryTap: () => _openDetail(selected),
            onDirectionsTap: () => _startNavToBay(query, selected),
          ),
          if (_viewModel.results.length > 1) ...[
            const SizedBox(height: SthavyaSpace.s6),
            Text(
              'Other bays nearby',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: SthavyaSpace.s3),
            for (final item in _viewModel.results)
              if (item.id != selected.id)
                Padding(
                  padding: const EdgeInsets.only(bottom: SthavyaSpace.s3),
                  child: _ResultRowCard(
                    listing: item,
                    onTap: () {
                      _viewModel.selectListing(item.id);
                      _openDetail(item);
                    },
                  ),
                ),
          ],
        ],
      );
    }

    // Default unconfirmed DEMO Civil Lines bay preview
    final fix = _mapSession.location.fix;
    final distM = fix == null
        ? null
        : haversineMeters(
            fix.point,
            const GeoPoint(
              DemoParkingPreview.latitude,
              DemoParkingPreview.longitude,
            ),
          );
    return KeyedSubtree(
      key: const Key('demo-parking-sheet'),
      child: _buildSingleScrollListing(
        context,
        title: DemoParkingPreview.title,
        area: DemoParkingPreview.locality,
        parkingTypeLabel: 'Covered',
        vehicleLabel: 'Sedan',
        hourlyRatePaise: DemoParkingPreview.sampleHourlyRatePaise,
        totalQuotePaise: null,
        durationLabel: formatDurationLabel(query.startAt, query.endAt),
        distanceMeters: distM,
        isDemo: true,
        isConfirmedAvailable: false,
        query: query,
        photoUrls: const [],
        onPrimaryTap: _checkDemoAvailability,
        onDirectionsTap: () {
          _mapSession.destination = const GeoPoint(
            DemoParkingPreview.latitude,
            DemoParkingPreview.longitude,
          );
          _mapSession.destinationLabel = DemoParkingPreview.title;
          _mapSession.calculateRoute();
        },
      ),
    );
  }

  /// Single-scroll listing detail inside the sheet (section 7.4).
  /// No inner tabs, no attribution text, no GPS waiting message, single DEMO stamp.
  Widget _buildSingleScrollListing(
    BuildContext context, {
    Key? key,
    required String title,
    required String area,
    required String parkingTypeLabel,
    required String vehicleLabel,
    required int hourlyRatePaise,
    required int? totalQuotePaise,
    required String durationLabel,
    required double? distanceMeters,
    required bool isDemo,
    required bool isConfirmedAvailable,
    required DiscoveryQuery query,
    required List<String> photoUrls,
    required VoidCallback onPrimaryTap,
    required VoidCallback onDirectionsTap,
  }) {
    final t = SthavyaTokens.of(context);
    final cleanTitle = stripDemoPrefix(title);

    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row: title + single DEMO stamp | price right-aligned
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: SthavyaSpace.s2,
                    runSpacing: SthavyaSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        cleanTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Residential, ${parkingTypeLabel.toLowerCase()}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.star_rounded, size: 16, color: t.kerb),
                      const SizedBox(width: 4),
                      Text(
                        '4.8',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(24 reviews)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: SthavyaSpace.s3),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatRupees(hourlyRatePaise),
                  style: sthavyaPrice(t.ink),
                ),
                Text(
                  'per hour',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: SthavyaSpace.s2),
        // Distance: never show "Waiting for GPS".
        if (distanceMeters != null)
          Row(
            children: [
              Icon(LucideIcons.mapPin, size: 15, color: t.inkMuted),
              const SizedBox(width: 5),
              Text(
                '${formatDistance(distanceMeters)} from you',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          )
        else if (_mapSession.location.status != LocationAccess.ready)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _mapSession.location.requestFix,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
              ),
              child: const Text('Turn on location to see distance'),
            ),
          ),

        const SizedBox(height: SthavyaSpace.s3),
        if (!isConfirmedAvailable) ...[
          SthavyaNoticeBanner(
            isWarning: true,
            message:
                "Availability for ${formatIstWindow(query.startAt, query.endAt)} isn't confirmed yet.",
          ),
          const SizedBox(height: SthavyaSpace.s3),
        ],

        // Time window row
        Divider(height: 1, color: t.line),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatIstWindow(query.startAt, query.endAt),
                      style: SthavyaTheme.tabular(
                        Theme.of(context).textTheme.bodyLarge ??
                            const TextStyle(),
                      ),
                    ),
                    if (totalQuotePaise != null)
                      Text(
                        '${formatRupees(totalQuotePaise)} total for $durationLabel',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _openTripEditor(context),
                child: const Text('Change'),
              ),
            ],
          ),
        ),

        // Primary action + 52x52 tonal Directions icon button
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onPrimaryTap,
                child: Text(
                  isConfirmedAvailable ? 'Request booking' : 'Check availability',
                ),
              ),
            ),
            const SizedBox(width: SthavyaSpace.s3),
            Semantics(
              button: true,
              label: 'Directions',
              child: Tooltip(
                message: 'Directions',
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: onDirectionsTap,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(52, 52),
                    ),
                    child: Icon(
                      LucideIcons.cornerUpRight,
                      size: 22,
                      color: t.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: SthavyaSpace.s5),
        // Horizontal 4:3 photo strip (no "Photos by owner" header)
        SizedBox(
          height: 160,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _PhotoStripTile(
                alignment: Alignment.centerLeft,
                url: photoUrls.isNotEmpty ? photoUrls.first : null,
                badge: '360° view',
              ),
              const SizedBox(width: SthavyaSpace.s3),
              _PhotoStripTile(
                alignment: Alignment.center,
                url: photoUrls.length > 1 ? photoUrls[1] : null,
              ),
              const SizedBox(width: SthavyaSpace.s3),
              _PhotoStripTile(
                alignment: Alignment.centerRight,
                url: photoUrls.length > 2 ? photoUrls[2] : null,
              ),
            ],
          ),
        ),

        const SizedBox(height: SthavyaSpace.s5),
        // Facts as icon + text pairs (no middle dots)
        Wrap(
          spacing: SthavyaSpace.s5,
          runSpacing: SthavyaSpace.s2,
          children: [
            _FactItem(icon: LucideIcons.warehouse, label: parkingTypeLabel),
            _FactItem(icon: LucideIcons.ruler, label: 'Fits $vehicleLabel'),
            _FactItem(icon: LucideIcons.mapPin, label: area),
          ],
        ),

        const SizedBox(height: SthavyaSpace.s6),
        // Reviews (clean rows, no repeated DEMO stamps)
        Row(
          children: [
            Text('4.8', style: sthavyaPrice(t.ink, size: 22)),
            const SizedBox(width: 6),
            for (var i = 0; i < 5; i++)
              Icon(Icons.star_rounded, size: 16, color: t.kerb),
            const SizedBox(width: 6),
            Text(
              '24 reviews',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: SthavyaSpace.s3),
        const _ReviewRow(
          author: 'Aarav Verma',
          when: '2 days ago',
          text:
              'Wide gated entry and shaded roof in Civil Lines. Easy to park a sedan without tight turns.',
        ),
        const SizedBox(height: SthavyaSpace.s3),
        const _ReviewRow(
          author: 'Priya Sahu',
          when: '1 week ago',
          text:
              'Clean tiled bay right near Circuit House Road. Felt safe during afternoon errands.',
        ),
      ],
    );
  }

  /// Trip editor full modal sheet (section 7.2).
  void _openTripEditor(BuildContext context) {
    var draftQuery = _viewModel.query;
    var radius = draftQuery.radiusM;
    var parkingType = draftQuery.parkingType;
    var sort = draftQuery.sort;
    var vehicleType = draftQuery.vehicleType;
    var startAt = draftQuery.startAt;
    var endAt = draftQuery.endAt;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final t = SthavyaTokens.of(ctx);
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        SthavyaSpace.screenX,
                        0,
                        SthavyaSpace.screenX,
                        SthavyaSpace.s4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Filters & time',
                          style: Theme.of(ctx).textTheme.titleLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                  const SizedBox(height: SthavyaSpace.s4),
                  Text(
                    'When',
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(SthavyaRadius.control),
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: ctx,
                        initialDate: startAt,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (pickedDate == null || !ctx.mounted) return;
                      final pickedTime = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(startAt),
                      );
                      if (pickedTime == null || !ctx.mounted) return;
                      final nextStart = DateTime(
                        pickedDate.year,
                        pickedDate.month,
                        pickedDate.day,
                        pickedTime.hour,
                        pickedTime.minute,
                      );
                      final dur = endAt.difference(startAt);
                      final safeDur = dur.inMinutes >= 60
                          ? dur
                          : const Duration(hours: 2);
                      setSheetState(() {
                        startAt = nextStart;
                        endAt = nextStart.add(safeDur);
                      });
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: SthavyaSpace.s4,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: t.sunken,
                        borderRadius: BorderRadius.circular(
                          SthavyaRadius.control,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.clock,
                            size: 18,
                            color: t.inkMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              formatIstWindow(startAt, endAt),
                              style: SthavyaTheme.tabular(
                                Theme.of(ctx).textTheme.bodyLarge ??
                                    const TextStyle(),
                              ),
                            ),
                          ),
                          Text(
                            formatDurationLabel(startAt, endAt),
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: SthavyaSpace.s5),
                  Text(
                    'Vehicle',
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in _vehicleOptions.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: vehicleType == entry.key,
                          onSelected: (_) =>
                              setSheetState(() => vehicleType = entry.key),
                        ),
                    ],
                  ),

                  const SizedBox(height: SthavyaSpace.s5),
                  Text(
                    'Filters',
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in [1000, 3000, 5000])
                        ChoiceChip(
                          key: Key('filter-radius-$r'),
                          label: Text('${r ~/ 1000} km'),
                          selected: radius == r,
                          onSelected: (_) => setSheetState(() => radius = r),
                        ),
                      ChoiceChip(
                        label: const Text('Covered'),
                        selected: parkingType == 'COVERED',
                        onSelected: (_) => setSheetState(
                          () => parkingType =
                              parkingType == 'COVERED' ? null : 'COVERED',
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Open'),
                        selected: parkingType == 'OPEN',
                        onSelected: (_) => setSheetState(
                          () => parkingType =
                              parkingType == 'OPEN' ? null : 'OPEN',
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Lowest price'),
                        selected: sort == 'LOWEST_PRICE',
                        onSelected: (_) => setSheetState(
                          () => sort = sort == 'LOWEST_PRICE'
                              ? 'NEAREST'
                              : 'LOWEST_PRICE',
                        ),
                      ),
                    ],
                  ),

                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: t.surface,
                        border: Border(top: BorderSide(color: t.line)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          SthavyaSpace.screenX,
                          SthavyaSpace.s3,
                          SthavyaSpace.screenX,
                          SthavyaSpace.s4,
                        ),
                        child: FilledButton(
                          key: const Key('search-parking-btn'),
                          onPressed: () {
                            _viewModel.updateVehicleType(vehicleType);
                            _viewModel.updateTimeWindow(startAt, endAt);
                            _viewModel.updateFilters(
                              radiusM: radius,
                              parkingType: () => parkingType,
                              sort: sort,
                            );
                            Navigator.of(sheetCtx).pop();
                            _runSearch();
                          },
                          child: const Text('Apply filters'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _runSearch() async {
    _mapSession.closeDemoSheet();
    await _viewModel.search();
    if (_viewModel.results.isNotEmpty) {
      final ref = _referenceOrigin(_viewModel.query).point;
      final available = _viewModel.results.where((r) => r.isAvailable);
      final candidates = available.isNotEmpty ? available : _viewModel.results;
      var closest = candidates.first;
      var closestDist = haversineMeters(
        ref,
        GeoPoint(closest.approxLat, closest.approxLng),
      );
      for (final c in candidates.skip(1)) {
        final d = haversineMeters(ref, GeoPoint(c.approxLat, c.approxLng));
        if (d < closestDist) {
          closest = c;
          closestDist = d;
        }
      }
      _viewModel.selectListing(closest.id);
    }
  }

  Future<void> _checkDemoAvailability() async {
    _viewModel.selectPlace(
      DemoParkingPreview.title,
      DemoParkingPreview.latitude,
      DemoParkingPreview.longitude,
    );
    _searchController.text = DemoParkingPreview.title;
    await _runSearch();
    if (!mounted) return;
    if (_viewModel.results.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No bay available for this time window.'),
        ),
      );
      return;
    }
    final nearest = _viewModel.results.reduce(
      (a, b) => a.distanceM <= b.distanceM ? a : b,
    );
    _openDetail(nearest);
  }

  Widget _loadingSkeleton() {
    const sample = DiscoveryListing(
      id: 'skel',
      title: 'Civil Lines covered bay',
      locality: 'Civil Lines, Raipur',
      approxLat: 21.24,
      approxLng: 81.65,
      distanceM: 500,
      parkingType: 'COVERED',
      lengthM: 5,
      widthM: 2.5,
      vehicleTypes: ['SEDAN'],
      hourlyRatePaise: 3000,
      quoteAmountPaise: 6000,
      photos: [],
      isDemo: true,
    );
    return Skeletonizer(
      enabled: true,
      child: Column(
        children: [
          _ResultRowCard(listing: sample, onTap: () {}),
          const SizedBox(height: SthavyaSpace.s3),
          _ResultRowCard(listing: sample, onTap: () {}),
        ],
      ),
    );
  }

  void _openDetail(DiscoveryListing listing) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(
          repository: widget.repository,
          bookingRepository: widget.bookingRepository,
          listing: listing,
          query: _viewModel.query,
        ),
      ),
    );
  }
}

class _ResultRowCard extends StatelessWidget {
  const _ResultRowCard({required this.listing, required this.onTap});

  final DiscoveryListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final cleanTitle = stripDemoPrefix(listing.title);
    return SthavyaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(SthavyaSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(SthavyaRadius.surface),
            child: Image.asset(
              'assets/images/demo_raipur_parking_360.jpg',
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              cacheWidth: 160,
            ),
          ),
          const SizedBox(width: SthavyaSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      cleanTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  listing.locality,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                if (!listing.isAvailable) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      listing.occupiedUntil != null
                          ? 'Occupied · Free at ${formatIstClock(listing.occupiedUntil!)}'
                          : 'Already occupied',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF991B1B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Wrap(
                  spacing: 12,
                  children: [
                    _FactItem(
                      icon: LucideIcons.warehouse,
                      label: listing.parkingType == 'COVERED'
                          ? 'Covered'
                          : 'Open',
                    ),
                    _FactItem(
                      icon: LucideIcons.mapPin,
                      label: formatDistance(listing.distanceM.toDouble()),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            listing.isAvailable
                ? formatRupees(listing.hourlyRatePaise)
                : 'Full',
            style: sthavyaPrice(
              listing.isAvailable ? t.ink : const Color(0xFF991B1B),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoStripTile extends StatelessWidget {
  const _PhotoStripTile({
    required this.alignment,
    this.url,
    this.badge,
  });

  final Alignment alignment;
  final String? url;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final image = (url != null && url!.isNotEmpty)
        ? Image.network(
            url!,
            width: 220,
            height: 160,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Image.asset(
              'assets/images/demo_raipur_parking_360.jpg',
              width: 220,
              height: 160,
              fit: BoxFit.cover,
              alignment: alignment,
              cacheWidth: 440,
            ),
          )
        : Image.asset(
            'assets/images/demo_raipur_parking_360.jpg',
            width: 220,
            height: 160,
            fit: BoxFit.cover,
            alignment: alignment,
            cacheWidth: 440,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(SthavyaRadius.surface),
      child: Stack(
        children: [
          image,
          if (badge != null)
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(SthavyaRadius.plate),
                ),
                child: Text(
                  badge!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: t.ink,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FactItem extends StatelessWidget {
  const _FactItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: t.inkMuted),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.author,
    required this.when,
    required this.text,
  });

  final String author;
  final String when;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.sunken,
            shape: BoxShape.circle,
          ),
          child: Text(
            author[0],
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: t.ink,
            ),
          ),
        ),
        const SizedBox(width: SthavyaSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    author,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: t.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(when, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: t.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickPickCard extends StatelessWidget {
  const _QuickPickCard({
    required this.icon,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.accentSoft,
    required this.onTap,
  });

  final IconData icon;
  final String badge;
  final String title;
  final String subtitle;
  final Color accent;
  final Color accentSoft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Material(
      color: accentSoft,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, size: 13, color: accent),
                  const SizedBox(width: 4),
                  Text(
                    badge,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.labelMedium ??
                          const TextStyle(),
                    ).copyWith(
                      color: t.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SthavyaTheme.tabular(
                  Theme.of(context).textTheme.bodySmall ?? const TextStyle(),
                ).copyWith(
                  color: t.inkSoft,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingMapChip extends StatelessWidget {
  const _FloatingMapChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.accent,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final fg = selected
        ? Colors.white
        : accent ?? t.ink;
    final bg = selected
        ? SthavyaColors.primary
        : t.surface;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? SthavyaColors.primary : t.line,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: SthavyaTheme.tabular(
                    Theme.of(context).textTheme.labelMedium ??
                        const TextStyle(),
                  ).copyWith(
                    color: fg,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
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
