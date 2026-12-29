import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';
import 'package:sthavya_mobile/features/discovery/presentation/discovery_map_card.dart';
import 'package:sthavya_mobile/features/discovery/presentation/discovery_view_model.dart';
import 'package:sthavya_mobile/features/discovery/presentation/listing_detail_screen.dart';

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
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _viewModel = DiscoveryViewModel(widget.repository);
    _searchController = TextEditingController(
      text: _viewModel.query.destinationLabel,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        final query = _viewModel.query;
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
            if (!_viewModel.hasSearched || !_viewModel.isMapView) ...[
              DiscoveryMapCard(
                centerLat: query.latitude,
                centerLng: query.longitude,
                radiusM: query.radiusM,
                results: _viewModel.hasSearched ? _viewModel.results : const [],
                selectedListingId: _viewModel.selectedListingId,
                height: 200,
                onSelectLocation: (point) {
                  _viewModel.selectLocation(point.latitude, point.longitude);
                  _searchController.text = _viewModel.query.destinationLabel;
                },
                onSelectListing: (id) {
                  _viewModel.selectListing(id);
                  _viewModel.setMapView(true);
                },
              ),
              const SizedBox(height: SthavyaSpacing.md),
            ],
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
            else if (_viewModel.isMapView)
              _buildMapPreview(context)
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

  Widget _buildMapPreview(BuildContext context) {
    final results = _viewModel.results;
    final selected = results.firstWhere(
      (r) => r.id == _viewModel.selectedListingId,
      orElse: () => results.first,
    );

    return Column(
      key: const Key('discovery-map-view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DiscoveryMapCard(
          centerLat: _viewModel.query.latitude,
          centerLng: _viewModel.query.longitude,
          radiusM: _viewModel.query.radiusM,
          results: results,
          selectedListingId: selected.id,
          height: 300,
          onSelectLocation: (point) {
            _viewModel.selectLocation(point.latitude, point.longitude);
            _searchController.text = _viewModel.query.destinationLabel;
          },
          onSelectListing: _viewModel.selectListing,
        ),
        const SizedBox(height: SthavyaSpacing.sm),
        Text(
          'DEMO · Approximate pins shown until booking confirmation.',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: SthavyaSpacing.md),
        _ResultCard(listing: selected, onTap: () => _openDetail(selected)),
      ],
    );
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
