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
    if (sthavyaNativeMapEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapSession.location.requestFix();
      });
    }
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
      MapPin(
        id: 'demo-civil-lines',
        latitude: DemoParkingPreview.latitude,
        longitude: DemoParkingPreview.longitude,
        label: formatRupees(DemoParkingPreview.sampleHourlyRatePaise),
        selected: _mapSession.showDemoSheet,
        demo: true,
      ),
      for (final listing in results)
        MapPin(
          id: listing.id,
          latitude: listing.approxLat,
          longitude: listing.approxLng,
          label: formatRupees(listing.hourlyRatePaise),
          selected: listing.id == selected?.id && !_mapSession.showDemoSheet,
        ),
    ];

    final active = _mapSession.activeRoute;
    final screenH = MediaQuery.sizeOf(context).height;
    final sheetPx = (screenH * _sheetSize).clamp(0.0, screenH * 0.65);
    final showMapControls = _sheetSize < 0.56;

    return Stack(
      key: const Key('discovery-map-view'),
      children: [
        // Full-bleed map canvas
        Positioned.fill(
          child: InteractiveMap(
            session: _mapSession,
            pins: pins,
            onMapInteract: _collapseSheet,
            onPinTap: (id) {
              if (id == 'demo-civil-lines') {
                _mapSession.openDemoSheet();
                _mapSession.destination = const GeoPoint(
                  DemoParkingPreview.latitude,
                  DemoParkingPreview.longitude,
                );
                _mapSession.destinationLabel = DemoParkingPreview.title;
                if (_mapSession.location.fix != null) {
                  _mapSession.calculateRoute();
                }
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
                if (_mapSession.location.fix != null) {
                  _mapSession.calculateRoute();
                }
              }
              _expandSheet(0.42);
            },
          ),
        ),

        // Floating trip pill (top)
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
              child: _buildTripPill(context, query, floating: true),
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
              child: MapTopRightControls(session: _mapSession),
            ),
          ),
        ),

        // Single draggable bottom sheet
        _buildBottomSheet(context, query, selected, active),
      ],
    );
  }

  /// Signature 2-row floating trip pill (section 7.1).
  Widget _buildTripPill(
    BuildContext context,
    DiscoveryQuery query, {
    required bool floating,
  }) {
    final t = SthavyaTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final compactVehicle = textScale > 1.15;
    final vehicleLabel =
        _vehicleOptions[query.vehicleType] ?? query.vehicleType;
    final hasDest = _searchController.text.trim().isNotEmpty;

    final content = Material(
      color: t.surface,
      borderRadius: BorderRadius.circular(SthavyaRadius.surface),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Search icon + destination + clear / DEMO stamp
          InkWell(
            onTap: () => _openTripEditor(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(LucideIcons.search, size: 18, color: t.inkMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hasDest
                            ? _searchController.text
                            : 'Where are you parking?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: hasDest ? t.ink : t.inkMuted,
                          fontWeight:
                              hasDest ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (hasDest)
                      Semantics(
                        button: true,
                        label: 'Clear destination',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () {
                            _searchController.clear();
                            _mapSession.showRecentSuggestions();
                            setState(() {});
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              LucideIcons.x,
                              size: 16,
                              color: t.inkMuted,
                            ),
                          ),
                        ),
                      )
                    else
                      const SthavyaDemoBadge(),
                  ],
                ),
              ),
            ),
          ),
          Divider(height: 1, color: t.line),
          // Row 2: When | Vehicle | Filters
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _openTripEditor(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.clock,
                            size: 16,
                            color: t.inkMuted,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              formatIstWindow(query.startAt, query.endAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SthavyaTheme.tabular(
                                Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: t.ink) ??
                                    const TextStyle(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 22, color: t.line),
                InkWell(
                  key: const Key('discovery-vehicle'),
                  onTap: () => _openTripEditor(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.car, size: 16, color: t.inkMuted),
                        if (!compactVehicle) ...[
                          const SizedBox(width: 6),
                          Text(
                            vehicleLabel,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: t.ink),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Container(width: 1, height: 22, color: t.line),
                Semantics(
                  button: true,
                  label: 'Filters',
                  child: InkWell(
                    onTap: () => _openTripEditor(context),
                    child: SizedBox(
                      width: 48,
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            LucideIcons.slidersHorizontal,
                            size: 16,
                            color: t.ink,
                          ),
                          if (query.activeFilterCount > 0)
                            Positioned(
                              top: 10,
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
        ],
      ),
    );

    if (!floating) return content;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SthavyaRadius.surface),
        boxShadow: SthavyaShadow.float,
      ),
      child: content,
    );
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
      final fix = _mapSession.location.fix;
      final distM = fix == null
          ? null
          : haversineMeters(
              fix.point,
              GeoPoint(selected.approxLat, selected.approxLng),
            );
      final durationLabel = formatDurationLabel(query.startAt, query.endAt);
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
            onDirectionsTap: () {
              _mapSession.destination = GeoPoint(
                selected.approxLat,
                selected.approxLng,
              );
              _mapSession.destinationLabel = selected.title;
              _mapSession.calculateRoute();
            },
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
                      if (isDemo) const SthavyaDemoBadge(),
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
    var destController = TextEditingController(text: _searchController.text);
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
                          'Plan your parking',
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
                    'Destination',
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: destController,
                    onChanged: (v) {
                      _mapSession.onSearchChanged(v);
                      setSheetState(() {});
                    },
                    decoration: const InputDecoration(
                      hintText: 'Where are you parking?',
                      prefixIcon: Icon(LucideIcons.search, size: 18),
                    ),
                  ),
                  const SizedBox(height: SthavyaSpace.s2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final dest in DemoDestination.raipurSamples)
                        ActionChip(
                          label: Text(dest.label.replaceAll(', Raipur', '')),
                          onPressed: () {
                            destController.text = dest.label;
                            _viewModel.selectDestination(dest);
                            _mapSession.focus(dest.latitude, dest.longitude);
                            _mapSession.destination = GeoPoint(
                              dest.latitude,
                              dest.longitude,
                            );
                            _mapSession.destinationLabel = dest.label;
                            setSheetState(() {});
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: SthavyaSpace.s5),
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
                            _searchController.text = destController.text;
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
                          child: const Text('Find parking'),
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
                    if (listing.isDemo) const SthavyaDemoBadge(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  listing.locality,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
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
            formatRupees(listing.hourlyRatePaise),
            style: sthavyaPrice(t.ink),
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
