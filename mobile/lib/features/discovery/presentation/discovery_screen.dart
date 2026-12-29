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
  bool _sheetExpanded = false;
  int _sheetTab = 0;

  @override
  void initState() {
    super.initState();
    _viewModel = DiscoveryViewModel(widget.repository);
    _mapSession = MapSession();
    _searchController = TextEditingController(
      text: _viewModel.query.destinationLabel,
    );
    if (sthavyaNativeMapEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapSession.location.requestFix();
      });
    }
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _searchController.dispose();
    _mapSession.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _collapseSheet() {
    if (_sheetExpanded) {
      setState(() => _sheetExpanded = false);
    }
    if (_sheetController.isAttached && _sheetController.size > 0.14) {
      _sheetController.animateTo(
        0.10,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  void _expandSheet([double target = 0.68]) {
    setState(() => _sheetExpanded = target > 0.35);
    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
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
        if (_viewModel.isMapView) return _buildMapExperience(context, query);
        return ListView(
          padding: const EdgeInsets.all(SthavyaSpacing.lg),
          children: [
            if (widget.errorBanner case final msg?) ...[
              SthavyaNoticeBanner(message: msg, isError: true),
              const SizedBox(height: SthavyaSpacing.md),
            ],
            if (widget.noticeBanner case final msg?) ...[
              SthavyaNoticeBanner(message: msg),
              const SizedBox(height: SthavyaSpacing.md),
            ],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${widget.fullName}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        'Driver dashboard',
                        key: const Key('dashboard-title'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                if (widget.isOwner && widget.onSwitchToOwner != null)
                  OutlinedButton.icon(
                    key: const Key('switch-account-mode'),
                    onPressed: widget.onSwitchToOwner,
                    icon: const Icon(LucideIcons.repeat, size: 16),
                    label: const Text('Owner mode'),
                  ),
              ],
            ).sthavyaFadeSlide(context),
            const SizedBox(height: SthavyaSpacing.lg),
            SthavyaSearchBar(
              controller: _searchController,
              hintText: 'Where do you want to park?',
              activeFilterCount: query.activeFilterCount,
              onFilterTap: () => _openFilterSheet(context),
              onChanged: _mapSession.onSearchChanged,
              onSubmitted: (_) => _viewModel.search(),
            ),
            const SizedBox(height: SthavyaSpacing.sm),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: DemoDestination.raipurSamples.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final dest = DemoDestination.raipurSamples[index];
                  final selected = query.destinationLabel == dest.label;
                  return ChoiceChip(
                    label: Text(dest.label.replaceAll(', Raipur', '')),
                    selected: selected,
                    onSelected: (_) {
                      _viewModel.selectDestination(dest);
                      _searchController.text = dest.label;
                      _mapSession.focus(dest.latitude, dest.longitude);
                      _mapSession.destination = GeoPoint(
                        dest.latitude,
                        dest.longitude,
                      );
                      _mapSession.destinationLabel = dest.label;
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: SthavyaSpacing.md),
            SthavyaCard(
              padding: const EdgeInsets.all(SthavyaSpacing.md),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.car,
                    size: 18,
                    color: SthavyaColors.primary,
                  ),
                  const SizedBox(width: SthavyaSpacing.sm),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: const Key('discovery-vehicle'),
                        value: query.vehicleType,
                        isDense: true,
                        items: _vehicleOptions.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            _viewModel.updateVehicleType(value);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: SthavyaSpacing.sm),
                  InkWell(
                    borderRadius: BorderRadius.circular(SthavyaRadius.sm),
                    onTap: () => _pickTimeWindow(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.clock,
                            size: 13,
                            color: SthavyaColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatWindowLabel(query.startAt, query.endAt),
                            style:
                                SthavyaTheme.tabular(
                                  Theme.of(context).textTheme.bodySmall ??
                                      const TextStyle(),
                                ).copyWith(
                                  color: SthavyaColors.text,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SthavyaSpacing.md),
            FilledButton.icon(
              key: const Key('search-parking-btn'),
              onPressed: _viewModel.isLoading ? null : _viewModel.search,
              icon: const Icon(LucideIcons.search, size: 18),
              label: const Text('Search parking'),
            ),
            const SizedBox(height: SthavyaSpacing.lg),
            if (_viewModel.hasSearched) ...[
              Row(
                children: [
                  Text(
                    '${query.radiusM ~/ 1000} km radius · ${_viewModel.results.length} found',
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.titleSmall ??
                          const TextStyle(),
                    ),
                  ),
                  const Spacer(),
                  SegmentedButton<bool>(
                    key: const Key('view-mode-toggle'),
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(LucideIcons.list, size: 16),
                        label: Text('List'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(LucideIcons.map, size: 16),
                        label: Text('Map'),
                      ),
                    ],
                    selected: {_viewModel.isMapView},
                    onSelectionChanged: (selection) =>
                        _viewModel.setMapView(selection.first),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.md),
            ],
            if (_viewModel.isLoading)
              _loadingSkeleton()
            else if (_viewModel.errorMessage case final message?)
              SthavyaNoticeBanner(
                message: message,
                isError: true,
                action: TextButton(
                  onPressed: _viewModel.search,
                  child: const Text('Retry'),
                ),
              )
            else if (!_viewModel.hasSearched)
              const SthavyaEmptyState(
                title: 'Search Raipur DEMO parking',
                description: 'Pick a sample destination above and tap Search parking to check available bays and estimated quotes.',
              )
            else if (_viewModel.results.isEmpty)
              SthavyaEmptyState(
                title: 'No matching bays found',
                description: 'Try expanding the radius or adjusting vehicle and parking filters.',
                actionLabel: 'Adjust filters',
                actionIcon: LucideIcons.slidersHorizontal,
                onAction: () => _openFilterSheet(context),
              )
            else
              ..._viewModel.results.map(
                (listing) => Padding(
                  padding: const EdgeInsets.only(bottom: SthavyaSpacing.md),
                  child: _ResultCard(
                    listing: listing,
                    onTap: () => _openDetail(listing),
                  ),
                ),
              ),
          ],
        );
      },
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
        label: 'DEMO',
        selected: _mapSession.showDemoSheet,
        demo: true,
      ),
      for (final listing in results)
        MapPin(
          id: listing.id,
          latitude: listing.approxLat,
          longitude: listing.approxLng,
          label: '₹${(listing.hourlyRatePaise / 100).toStringAsFixed(0)}',
          selected: listing.id == selected?.id && !_mapSession.showDemoSheet,
        ),
    ];
    final fix = _mapSession.location.fix;
    final active = _mapSession.activeRoute;

    return Stack(
      key: const Key('discovery-map-view'),
      children: [
        Positioned.fill(
          child: InteractiveMap(
            session: _mapSession,
            pins: pins,
            onMapInteract: _collapseSheet,
            onPinTap: (id) {
              if (id == 'demo-civil-lines') {
                _mapSession.openDemoSheet();
                _expandSheet(0.36);
                return;
              }
              _mapSession.closeDemoSheet();
              _viewModel.selectListing(id);
              _expandSheet(0.36);
            },
          ),
        ),
        Positioned.fill(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Floating Google Maps-style search pill ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Material(
                    color: SthavyaColors.surface,
                    elevation: 4,
                    shadowColor: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(28),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 4, right: 8),
                            child: SthavyaBrandMark(size: 24),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: _mapSession.onSearchChanged,
                              onSubmitted: (_) => _runSearch(),
                              textInputAction: TextInputAction.search,
                              decoration: const InputDecoration(
                                hintText: 'Search here in Raipur',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                fillColor: Colors.transparent,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Clear search',
                              icon: const Icon(
                                LucideIcons.x,
                                size: 18,
                                color: SthavyaColors.textMuted,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                _mapSession.showRecentSuggestions();
                                setState(() {});
                              },
                            )
                          else
                            IconButton(
                              key: const Key('search-mic-btn'),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Voice search',
                              icon: const Icon(
                                LucideIcons.mic,
                                size: 18,
                                color: SthavyaColors.text,
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Voice search is not enabled in this demo build. Type a Raipur place or hold on the map.',
                                    ),
                                  ),
                                );
                              },
                            ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Filters',
                            icon: Badge(
                              isLabelVisible: query.activeFilterCount > 0,
                              label: Text('${query.activeFilterCount}'),
                              child: const Icon(
                                LucideIcons.slidersHorizontal,
                                size: 18,
                                color: SthavyaColors.text,
                              ),
                            ),
                            onPressed: () => _openFilterSheet(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // ── Suggestions dropdown (only when searching) ──
                if (_mapSession.suggestionsLoading ||
                    _mapSession.suggestions.isNotEmpty ||
                    _mapSession.suggestionsError != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: Material(
                      color: SthavyaColors.surface,
                      elevation: 6,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          children: [
                            if (_mapSession.suggestionsError case final error?)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                child: Text(
                                  error,
                                  style: const TextStyle(
                                    color: SthavyaColors.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            if (_mapSession.suggestionsLoading)
                              const LinearProgressIndicator(),
                            for (final place in _mapSession.suggestions)
                              ListTile(
                                dense: true,
                                leading: Icon(
                                  place.source == PlaceSource.savedDemo
                                      ? LucideIcons.bookmark
                                      : LucideIcons.mapPin,
                                  size: 16,
                                  color: SthavyaColors.primary,
                                ),
                                title: Text(
                                  place.label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(place.subtitle ?? ''),
                                onTap: () {
                                  _searchController.text = place.label;
                                  _viewModel.selectPlace(
                                    place.label,
                                    place.latitude,
                                    place.longitude,
                                  );
                                  _mapSession.selectSuggestion(place);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // ── Transparent floating chip row ──
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      _MapPillAction(
                        key: const Key('search-parking-btn'),
                        icon: LucideIcons.search,
                        label: _viewModel.isLoading ? 'Searching…' : 'Search',
                        primary: true,
                        onTap: _viewModel.isLoading ? null : _runSearch,
                      ),
                      if (_viewModel.hasSearched) ...[
                        const SizedBox(width: 8),
                        _MapPillAction(
                          key: const Key('view-mode-toggle'),
                          icon: LucideIcons.list,
                          label: 'List',
                          onTap: () => _viewModel.setMapView(false),
                        ),
                        const SizedBox(width: 6),
                        _MapPillAction(
                          icon: LucideIcons.map,
                          label: 'Map',
                          selected: true,
                          onTap: () => _viewModel.setMapView(true),
                        ),
                      ],
                      const SizedBox(width: 8),
                      _MapPillAction(
                        key: const Key('discovery-vehicle'),
                        icon: LucideIcons.car,
                        label:
                            _vehicleOptions[query.vehicleType] ??
                            query.vehicleType,
                        onTap: () => _pickVehicleType(context),
                      ),
                      const SizedBox(width: 8),
                      _MapPillAction(
                        icon: LucideIcons.clock,
                        label: _formatWindowLabel(query.startAt, query.endAt),
                        onTap: () => _pickTimeWindow(context),
                      ),
                      for (final dest in DemoDestination.raipurSamples) ...[
                        const SizedBox(width: 8),
                        _MapPillAction(
                          icon: LucideIcons.mapPin,
                          label: dest.label.replaceAll(', Raipur', ''),
                          selected: query.destinationLabel == dest.label,
                          onTap: () {
                            _viewModel.selectDestination(dest);
                            _searchController.text = dest.label;
                            final pt = GeoPoint(dest.latitude, dest.longitude);
                            _mapSession.selectedPoint = pt;
                            _mapSession.selectedAddress = dest.label;
                            _mapSession.destination = pt;
                            _mapSession.destinationLabel = dest.label;
                            _mapSession.focus(dest.latitude, dest.longitude);
                            if (_mapSession.location.fix != null) {
                              _mapSession.calculateRoute();
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                // ── Open map canvas with edge-anchored floating controls ──
                Expanded(
                  child: Stack(
                    children: [
                      if (fix != null)
                        Positioned(
                          top: 10,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: SthavyaColors.text.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(
                                SthavyaRadius.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  LucideIcons.navigation,
                                  size: 11,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '±${fix.accuracyMeters.round()} m',
                                  style: SthavyaTheme.tabular(
                                    const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        top: 10,
                        right: 12,
                        child: MapTopRightControls(session: _mapSession),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: MapBottomRightControls(
                          session: _mapSession,
                          onDirectionsTap: () {
                            if (_mapSession.destination == null &&
                                selected != null) {
                              _mapSession.destination = GeoPoint(
                                selected.approxLat,
                                selected.approxLng,
                              );
                              _mapSession.destinationLabel = selected.title;
                            } else if (_mapSession.destination == null) {
                              _mapSession.destination = const GeoPoint(
                                DemoParkingPreview.latitude,
                                DemoParkingPreview.longitude,
                              );
                              _mapSession.destinationLabel =
                                  DemoParkingPreview.title;
                            }
                            _mapSession.calculateRoute();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // ── Google Maps-style draggable bottom sheet ──
        _buildGoogleStyleSheet(context, selected, active),
      ],
    );
  }

  Widget _buildGoogleStyleSheet(
    BuildContext context,
    DiscoveryListing? selected,
    RouteAlternative? active,
  ) {
    return DraggableScrollableSheet(
      controller: _sheetController,
      initialChildSize: 0.28,
      minChildSize: 0.10,
      maxChildSize: 0.72,
      snap: true,
      snapSizes: const [0.10, 0.28, 0.72],
      builder: (context, scrollController) {
        return Material(
          color: SthavyaColors.surface,
          elevation: 12,
          shadowColor: Colors.black.withValues(alpha: 0.22),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final next = _sheetController.size > 0.45 ? 0.10 : 0.72;
                  _expandSheet(next);
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 8),
                  child: Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: SthavyaColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              if (_mapSession.selectedAddress != null ||
                  _mapSession.addressLoading) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.mapPin,
                        size: 13,
                        color: SthavyaColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _mapSession.addressLoading
                              ? 'Looking up address…'
                              : (_mapSession.selectedAddress ?? ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: SthavyaColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_mapSession.terrainNote case final note?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: SthavyaColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ),
              if (_mapSession.location.message case final message?) ...[
                SthavyaNoticeBanner(
                  message: message,
                  isError: _mapSession.location.status != LocationAccess.ready,
                  action:
                      _mapSession.location.status ==
                          LocationAccess.deniedForever
                      ? TextButton(
                          onPressed: _mapSession.location.openSettings,
                          child: const Text('Settings'),
                        )
                      : _mapSession.location.status ==
                            LocationAccess.serviceDisabled
                      ? TextButton(
                          onPressed: _mapSession.location.openLocationSettings,
                          child: const Text('Location'),
                        )
                      : null,
                ),
                const SizedBox(height: 6),
              ],
              if (_mapSession.routeLoading) const LinearProgressIndicator(),
              if (_mapSession.routeError case final error?) ...[
                SthavyaNoticeBanner(message: error, isError: true),
                const SizedBox(height: 6),
              ],
              if (active != null) ...[
                _routeCard(context, active),
                const SizedBox(height: 8),
              ],
              _mapSheet(context, selected),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickVehicleType(BuildContext context) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _vehicleOptions.entries)
              ListTile(
                leading: const Icon(LucideIcons.car, size: 18),
                title: Text(entry.value),
                trailing: _viewModel.query.vehicleType == entry.key
                    ? const Icon(
                        LucideIcons.check,
                        size: 18,
                        color: SthavyaColors.primary,
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(entry.key),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      _viewModel.updateVehicleType(chosen);
    }
  }

  Widget _routeCard(BuildContext context, RouteAlternative active) {
    final plan = _mapSession.route!;
    final fix = _mapSession.location.fix;
    final step = active.steps.isEmpty || fix == null
        ? null
        : active.steps[upcomingStepIndex(fix.point, active.steps)];
    final remaining = fix == null
        ? null
        : remainingPolylineMeters(fix.point, active.geometry);
    final remainingSeconds = remaining == null || active.distanceMeters == 0
        ? null
        : active.durationSeconds * (remaining / active.distanceMeters);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${formatMeters(active.distanceMeters)} · ${formatSeconds(active.durationSeconds)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text('From the routing service. Not live traffic.'),
            if (step != null) ...[
              const SizedBox(height: 6),
              Text(
                step.instruction,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                '${formatMeters(haversineMeters(fix!.point, step.location))} to this maneuver',
              ),
            ] else if (active.steps.isEmpty)
              const Text('This response did not include turn-by-turn steps.'),
            if (_mapSession.navigating && remainingSeconds != null)
              Text(
                'About ${formatSeconds(remainingSeconds)} left along this route.',
              ),
            if (_mapSession.navMessage case final message?) Text(message),
            Wrap(
              spacing: 6,
              children: [
                for (final mode in TravelMode.values)
                  ChoiceChip(
                    label: Text(mode.name),
                    selected: _mapSession.travelMode == mode,
                    onSelected: (_) => _mapSession.setTravelMode(mode),
                  ),
              ],
            ),
            if (plan.alternatives.length > 1)
              Wrap(
                spacing: 6,
                children: [
                  for (var i = 0; i < plan.alternatives.length; i++)
                    ChoiceChip(
                      label: Text(
                        'Route ${i + 1} · ${formatMeters(plan.alternatives[i].distanceMeters)}',
                      ),
                      selected: _mapSession.alternativeIndex == i,
                      onSelected: (_) => _mapSession.selectAlternative(i),
                    ),
                ],
              ),
            Row(
              children: [
                if (!_mapSession.navigating)
                  FilledButton(
                    onPressed: _mapSession.startNavigation,
                    child: const Text('Start navigation'),
                  )
                else
                  FilledButton(
                    onPressed: _mapSession.cancelNavigation,
                    child: const Text('Cancel navigation'),
                  ),
                TextButton(
                  onPressed: _mapSession.clearRoute,
                  child: const Text('Clear route'),
                ),
                if (_mapSession.navigating && !_mapSession.follow)
                  TextButton(
                    onPressed: _mapSession.recenter,
                    child: const Text('Resume follow'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapSheet(BuildContext context, DiscoveryListing? selected) {
    if (_viewModel.isLoading) return const LinearProgressIndicator();
    if (_viewModel.errorMessage case final message?) {
      return SthavyaNoticeBanner(
        message: message,
        isError: true,
        action: TextButton(onPressed: _runSearch, child: const Text('Retry')),
      );
    }
    if (_viewModel.hasSearched &&
        _viewModel.results.isEmpty &&
        !_mapSession.showDemoSheet) {
      return SthavyaEmptyState(
        title: 'No matching bays found',
        description: 'Try expanding the radius or adjusting vehicle and parking filters.',
        actionLabel: 'Adjust filters',
        actionIcon: LucideIcons.slidersHorizontal,
        onAction: () => _openFilterSheet(context),
      );
    }
    if (_mapSession.showDemoSheet ||
        !_viewModel.hasSearched ||
        selected == null) {
      return _demoSheet(context);
    }
    final fromYou = _mapSession.location.fix == null
        ? null
        : haversineMeters(
            _mapSession.location.fix!.point,
            GeoPoint(selected.approxLat, selected.approxLng),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultCard(listing: selected, onTap: () => _openDetail(selected)),
        const SizedBox(height: 10),
        _buildPlaceDetailsBody(
          context,
          title: selected.title,
          subtitle:
              '${selected.parkingType == 'COVERED' ? 'Covered' : 'Open'} bay · ${selected.locality}',
          distanceText: fromYou == null
              ? 'Capacity not supplied'
              : '${formatMeters(fromYou)} from you · capacity not supplied',
          primaryLabel: 'Book parking',
          onPrimaryTap: () => _openDetail(selected),
          onDirectionsTap: () {
            _mapSession.destination = GeoPoint(
              selected.approxLat,
              selected.approxLng,
            );
            _mapSession.destinationLabel = selected.title;
            _mapSession.calculateRoute();
          },
          photoUrls: selected.photos
              .map((p) => p.storagePath)
              .where((path) => path.startsWith('http'))
              .toList(),
          isDemo: selected.isDemo,
        ),
      ],
    );
  }

  Widget _demoSheet(BuildContext context) {
    final fix = _mapSession.location.fix;
    final fromYou = fix == null
        ? null
        : haversineMeters(
            fix.point,
            const GeoPoint(
              DemoParkingPreview.latitude,
              DemoParkingPreview.longitude,
            ),
          );
    return Container(
      key: const Key('demo-parking-sheet'),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: _buildPlaceDetailsBody(
        context,
        title: DemoParkingPreview.title,
        subtitle:
            'Covered residential bay · ${DemoParkingPreview.locality} · ₹${(DemoParkingPreview.sampleHourlyRatePaise / 100).toStringAsFixed(0)}/hr',
        distanceText: fromYou == null
            ? 'Waiting for GPS to measure distance'
            : '${formatMeters(fromYou)} from you',
        primaryLabel: 'Search and book',
        onPrimaryTap: _bookDemo,
        onDirectionsTap: () {
          _mapSession.destination = const GeoPoint(
            DemoParkingPreview.latitude,
            DemoParkingPreview.longitude,
          );
          _mapSession.destinationLabel = DemoParkingPreview.title;
          _mapSession.calculateRoute();
        },
        photoUrls: const [],
        isDemo: true,
        note: DemoParkingPreview.note,
      ),
    );
  }

  Widget _buildPlaceDetailsBody(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String distanceText,
    required String primaryLabel,
    required VoidCallback onPrimaryTap,
    required VoidCallback onDirectionsTap,
    required List<String> photoUrls,
    required bool isDemo,
    String? note,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (isDemo) const SthavyaDemoBadge(),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Text(
              '4.8',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(width: 4),
            for (var i = 0; i < 5; i++)
              const Icon(
                Icons.star_rounded,
                size: 15,
                color: Color(0xFFF59E0B),
              ),
            const SizedBox(width: 4),
            Text(
              '(24 · DEMO)',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: SthavyaColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          '$subtitle · $distanceText',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: SthavyaColors.textSecondary),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _MapPillAction(
                icon: LucideIcons.calendarCheck,
                label: primaryLabel,
                primary: true,
                onTap: onPrimaryTap,
              ),
              const SizedBox(width: 8),
              _MapPillAction(
                icon: LucideIcons.cornerUpRight,
                label: 'Directions',
                selected: true,
                onTap: onDirectionsTap,
              ),
              const SizedBox(width: 8),
              _MapPillAction(
                icon: _sheetExpanded
                    ? LucideIcons.chevronDown
                    : LucideIcons.chevronUp,
                label: _sheetExpanded ? 'Collapse' : 'Photos & reviews',
                onTap: () => setState(() => _sheetExpanded = !_sheetExpanded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // ── Google Maps-style Owner Photos Collage ──
        Text(
          'Photos by owner',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        _buildOwnerPhotoCollage(photoUrls),
        const SizedBox(height: 14),
        // ── Google Maps-style Underline Tabs ──
        Row(
          children: [
            _buildSheetTab('Overview', 0),
            _buildSheetTab('Photos', 1),
            _buildSheetTab('Reviews', 2),
          ],
        ),
        const Divider(height: 1),
        const SizedBox(height: 12),
        if (_sheetTab == 0) ...[
          if (note != null) ...[
            Text(
              note,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: SthavyaColors.textSecondary),
            ),
            const SizedBox(height: 12),
          ],
          _buildReviewsSection(context),
        ] else if (_sheetTab == 1) ...[
          _buildOwnerPhotoCollage(photoUrls),
        ] else ...[
          _buildReviewsSection(context),
        ],
      ],
    );
  }

  Widget _buildSheetTab(String label, int index) {
    final active = _sheetTab == index;
    return InkWell(
      onTap: () => setState(() => _sheetTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? SthavyaColors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? SthavyaColors.primary : SthavyaColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildOwnerPhotoCollage(List<String> photoUrls) {
    Widget photoTile(Alignment alignment, {String? url}) {
      if (url != null && url.isNotEmpty) {
        return Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'assets/images/demo_raipur_parking_360.jpg',
            fit: BoxFit.cover,
            alignment: alignment,
          ),
        );
      }
      return Image.asset(
        'assets/images/demo_raipur_parking_360.jpg',
        fit: BoxFit.cover,
        alignment: alignment,
      );
    }

    return SizedBox(
      height: 180,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox.expand(
                child: photoTile(
                  Alignment.centerLeft,
                  url: photoUrls.isNotEmpty ? photoUrls.first : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox.expand(
                      child: photoTile(
                        Alignment.center,
                        url: photoUrls.length > 1 ? photoUrls[1] : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox.expand(
                      child: photoTile(
                        Alignment.centerRight,
                        url: photoUrls.length > 2 ? photoUrls[2] : null,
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
  }

  Widget _buildReviewsSection(BuildContext context) {
    const sampleReviews = [
      (
        author: 'Aarav Verma',
        time: '2 days ago · DEMO',
        stars: 5,
        text: 'Wide gated entry and shaded roof in Civil Lines. Easy to park a sedan without tight turns.',
      ),
      (
        author: 'Priya Sahu',
        time: '1 week ago · DEMO',
        stars: 5,
        text: 'Clean tiled bay right near Circuit House Road. Felt very safe during afternoon errands.',
      ),
      (
        author: 'Rohan Tiwari',
        time: '2 weeks ago · DEMO',
        stars: 4,
        text: 'Smooth check-in and accurate pin location on the map. Good lighting at dusk.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Reviews',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            const SthavyaDemoBadge(),
          ],
        ),
        const SizedBox(height: 8),
        for (final review in sampleReviews) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SthavyaColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SthavyaColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: SthavyaColors.primarySoft,
                      child: Text(
                        review.author[0],
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SthavyaColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            review.author,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            review.time,
                            style: const TextStyle(
                              fontSize: 11,
                              color: SthavyaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (var i = 0; i < review.stars; i++)
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: Color(0xFFF59E0B),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  review.text,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: SthavyaColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Future<void> _runSearch() async {
    _mapSession.closeDemoSheet();
    await _viewModel.search();
  }

  Future<void> _bookDemo() async {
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
          content: Text(
            'No STHAVYA bay was returned for this DEMO pin. Nothing was booked.',
          ),
        ),
      );
      return;
    }
    final nearest = _viewModel.results.reduce(
      (a, b) => a.distanceM <= b.distanceM ? a : b,
    );
    _openDetail(nearest);
  }

  String _formatWindowLabel(DateTime start, DateTime end) {
    String two(int n) => n.toString().padLeft(2, '0');
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final dayLabel =
        start.year == now.year &&
            start.month == now.month &&
            start.day == now.day
        ? 'Today'
        : start.year == tomorrow.year &&
              start.month == tomorrow.month &&
              start.day == tomorrow.day
        ? 'Tomorrow'
        : '${two(start.day)}/${two(start.month)}';
    return '$dayLabel ${two(start.hour)}:${two(start.minute)}–${two(end.hour)}:${two(end.minute)}';
  }

  Future<void> _pickTimeWindow(BuildContext context) async {
    final current = _viewModel.query;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current.startAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (pickedDate == null || !context.mounted) return;
    final pickedStart = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current.startAt),
    );
    if (pickedStart == null || !context.mounted) return;
    final startAt = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedStart.hour,
      pickedStart.minute,
    );
    final duration = current.endAt.difference(current.startAt);
    final safeDuration = duration.inMinutes >= 60
        ? duration
        : const Duration(hours: 2);
    _viewModel.updateTimeWindow(startAt, startAt.add(safeDuration));
  }

  Widget _loadingSkeleton() {
    const sample = DiscoveryListing(
      id: 'skel',
      title: 'DEMO Covered Bay',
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
          _ResultCard(listing: sample, onTap: () {}),
          const SizedBox(height: SthavyaSpacing.md),
          _ResultCard(listing: sample, onTap: () {}),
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

  void _openFilterSheet(BuildContext context) {
    var radius = _viewModel.query.radiusM;
    var parkingType = _viewModel.query.parkingType;
    var sort = _viewModel.query.sort;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filters', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: SthavyaSpacing.lg),
              Text('Radius', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [1000, 3000, 5000].map((r) {
                  return ChoiceChip(
                    key: Key('filter-radius-$r'),
                    label: Text('${r ~/ 1000} km'),
                    selected: radius == r,
                    onSelected: (_) => setSheetState(() => radius = r),
                  );
                }).toList(),
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              Text(
                'Parking type',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Any'),
                    selected: parkingType == null,
                    onSelected: (_) => setSheetState(() => parkingType = null),
                  ),
                  ChoiceChip(
                    label: const Text('Open'),
                    selected: parkingType == 'OPEN',
                    onSelected: (_) =>
                        setSheetState(() => parkingType = 'OPEN'),
                  ),
                  ChoiceChip(
                    label: const Text('Covered'),
                    selected: parkingType == 'COVERED',
                    onSelected: (_) =>
                        setSheetState(() => parkingType = 'COVERED'),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              Text('Sort by', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Nearest'),
                    selected: sort == 'NEAREST',
                    onSelected: (_) => setSheetState(() => sort = 'NEAREST'),
                  ),
                  ChoiceChip(
                    label: const Text('Lowest price'),
                    selected: sort == 'LOWEST_PRICE',
                    onSelected: (_) =>
                        setSheetState(() => sort = 'LOWEST_PRICE'),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.xl),
              FilledButton(
                key: const Key('apply-filters-btn'),
                onPressed: () {
                  _viewModel.updateFilters(
                    radiusM: radius,
                    parkingType: () => parkingType,
                    sort: sort,
                  );
                  Navigator.of(sheetContext).pop();
                  _viewModel.search();
                },
                child: const Text('Apply filters'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.listing, required this.onTap});

  final DiscoveryListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SthavyaCard(
      key: Key('discovery-result-${listing.id}'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (listing.isDemo) const SthavyaDemoBadge(),
              const SizedBox(width: 8),
              Text(
                listing.parkingType,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '${listing.distanceM} m line',
                style: SthavyaTheme.tabular(
                  Theme.of(context).textTheme.bodySmall ?? const TextStyle(),
                ),
              ),
            ],
          ),
          const SizedBox(height: SthavyaSpacing.md),
          Text(listing.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(listing.locality, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: SthavyaSpacing.md),
          Row(
            children: [
              Text(
                '₹${(listing.hourlyRatePaise / 100).toStringAsFixed(0)}/hr · ₹${(listing.quoteAmountPaise / 100).toStringAsFixed(0)} estimated total',
                style: SthavyaTheme.tabular(
                  Theme.of(context).textTheme.titleSmall ?? const TextStyle(),
                ).copyWith(color: SthavyaColors.primary),
              ),
              const Spacer(),
              const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: SthavyaColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapPillAction extends StatelessWidget {
  const _MapPillAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final background = primary
        ? SthavyaColors.primary
        : selected
        ? SthavyaColors.primarySoft
        : SthavyaColors.surface;
    final foreground = primary
        ? Colors.white
        : selected
        ? SthavyaColors.primary
        : SthavyaColors.text;
    final borderColor = primary
        ? SthavyaColors.primaryPressed
        : selected
        ? SthavyaColors.primaryBorder
        : SthavyaColors.border;
    return Material(
      color: background,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.14),
      shape: StadiumBorder(side: BorderSide(color: borderColor)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
