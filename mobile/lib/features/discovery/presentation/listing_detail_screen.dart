import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/presentation/booking_review_screen.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({
    required this.repository,
    required this.listing,
    required this.query,
    this.bookingRepository,
    super.key,
  });

  final DiscoveryRepository repository;
  final BookingRepository? bookingRepository;
  final DiscoveryListing listing;
  final DiscoveryQuery query;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  static const _weekdays = {
    1: 'Mon',
    2: 'Tue',
    3: 'Wed',
    4: 'Thu',
    5: 'Fri',
    6: 'Sat',
    7: 'Sun',
  };

  DiscoveryListingDetail? _detail;
  String? _error;
  bool _loading = true;
  List<String> _photoUrls = const [];
  int _activePhotoIndex = 0;
  late int _selectedHours = widget.query.endAt
      .difference(widget.query.startAt)
      .inMinutes
      .clamp(60, 720) ~/
      60;

  static const _quickHours = [1, 2, 3, 4, 6, 8];

  DateTime get _endAt =>
      widget.query.startAt.add(Duration(hours: _selectedHours));

  String _formatClock(DateTime dt) {
    final hour24 = dt.hour;
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = hour24 >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $ampm';
  }

  void _setHours(int hours) {
    final next = hours.clamp(1, 12);
    if (next == _selectedHours) return;
    setState(() => _selectedHours = next);
  }

  @override
  void initState() {
    super.initState();
    _load();
    _resolvePhotoUrls(widget.listing.photos.map((p) => p.storagePath).toList());
  }

  Future<void> _resolvePhotoUrls(List<String> paths) async {
    if (paths.isEmpty) return;
    final urls = <String>[];
    for (final path in paths) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        urls.add(path);
        continue;
      }
      try {
        final signed = await Supabase.instance.client.storage
            .from('listing-media')
            .createSignedUrl(path, 3600);
        if (signed.isNotEmpty) urls.add(signed);
      } catch (_) {
        // Skip unreadable paths gracefully.
      }
    }
    if (mounted && urls.isNotEmpty) {
      setState(() => _photoUrls = urls);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await widget.repository.getListingDetail(
        widget.listing.id,
        startAt: widget.query.startAt,
        endAt: widget.query.endAt,
      );
      if (mounted) setState(() => _detail = detail);
      if (detail.photos.isNotEmpty) {
        await _resolvePhotoUrls(
          detail.photos.map((p) => p.storagePath).toList(),
        );
      }
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final l = widget.listing;
    final detail = _detail;
    final hourlyPaise = detail?.hourlyRatePaise ?? l.hourlyRatePaise;
    final isAvailable = detail?.isAvailable ?? l.isAvailable;
    final occupiedUntil = detail?.occupiedUntil ?? l.occupiedUntil;
    final freeAtLabel = occupiedUntil != null
        ? formatIstClock(occupiedUntil)
        : null;
    final quotePaise = hourlyPaise * _selectedHours;
    final updatedQuery = widget.query.copyWith(endAt: _endAt);
    final updatedListing = DiscoveryListing(
      id: l.id,
      title: l.title,
      locality: l.locality,
      approxLat: l.approxLat,
      approxLng: l.approxLng,
      distanceM: l.distanceM,
      parkingType: l.parkingType,
      lengthM: l.lengthM,
      widthM: l.widthM,
      vehicleTypes: l.vehicleTypes,
      hourlyRatePaise: hourlyPaise,
      quoteAmountPaise: quotePaise,
      photos: l.photos,
      isDemo: l.isDemo,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Parking details')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(SthavyaSpacing.lg),
              children: [
                SthavyaCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(SthavyaRadius.card),
                        ),
                        child: SizedBox(
                          height: 200,
                          width: double.infinity,
                          child: _photoUrls.isNotEmpty
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    PageView.builder(
                                      itemCount: _photoUrls.length,
                                      onPageChanged: (i) =>
                                          setState(() => _activePhotoIndex = i),
                                      itemBuilder: (_, index) => Image.network(
                                        _photoUrls[index],
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          color: SthavyaColors.primarySoft,
                                          alignment: Alignment.center,
                                          child: SvgPicture.asset(
                                            'assets/svg/parking_empty.svg',
                                            width: 170,
                                            height: 110,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_photoUrls.length > 1)
                                      Positioned(
                                        bottom: 10,
                                        left: 0,
                                        right: 0,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            for (
                                              var i = 0;
                                              i < _photoUrls.length;
                                              i++
                                            )
                                              Container(
                                                width:
                                                    i == _activePhotoIndex
                                                    ? 18
                                                    : 6,
                                                height: 6,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      i == _activePhotoIndex
                                                      ? Colors.white
                                                      : Colors.white54,
                                                  borderRadius:
                                                      BorderRadius.circular(3),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                  ],
                                )
                              : Container(
                                  color: SthavyaColors.primarySoft,
                                  alignment: Alignment.center,
                                  child: SvgPicture.asset(
                                    'assets/svg/parking_empty.svg',
                                    width: 170,
                                    height: 110,
                                  ),
                                ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(SthavyaSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: SthavyaSpacing.sm,
                              runSpacing: SthavyaSpacing.xs,
                              children: [
                                if (isAvailable)
                                  const SthavyaStatusBadge(status: 'APPROVED')
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(
                                        SthavyaRadius.pill,
                                      ),
                                    ),
                                    child: Text(
                                      freeAtLabel != null
                                          ? 'Occupied · Free at $freeAtLabel'
                                          : 'Already occupied',
                                      style: SthavyaTheme.tabular(
                                        Theme.of(context).textTheme.labelSmall ??
                                            const TextStyle(),
                                      ).copyWith(
                                        color: const Color(0xFF991B1B),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: SthavyaSpacing.md),
                            Text(
                              l.title,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.mapPin,
                                  size: 15,
                                  color: SthavyaColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${l.locality} · ${l.distanceM} m straight-line',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                            if (detail != null &&
                                detail.description.isNotEmpty) ...[
                              const SizedBox(height: SthavyaSpacing.md),
                              Text(
                                detail.description,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ).sthavyaFadeSlide(context),
                if (_loading) ...[
                  const SizedBox(height: SthavyaSpacing.md),
                  const LinearProgressIndicator(),
                ],
                if (_error case final msg?) ...[
                  const SizedBox(height: SthavyaSpacing.md),
                  SthavyaNoticeBanner(
                    message: msg,
                    isError: true,
                    action: TextButton(
                      onPressed: _load,
                      child: const Text('Retry'),
                    ),
                  ),
                ],
                const SizedBox(height: SthavyaSpacing.md),
                SthavyaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Parking duration',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            '${_formatClock(widget.query.startAt)} – ${_formatClock(_endAt)}',
                            style: SthavyaTheme.tabular(
                              Theme.of(context).textTheme.bodySmall ??
                                  const TextStyle(),
                            ).copyWith(color: t.inkSoft),
                          ),
                        ],
                      ),
                      const SizedBox(height: SthavyaSpacing.md),
                      Row(
                        children: [
                          IconButton.filledTonal(
                            key: const Key('duration-decrement'),
                            onPressed: _selectedHours > 1
                                ? () => _setHours(_selectedHours - 1)
                                : null,
                            icon: const Icon(LucideIcons.minus, size: 18),
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                '$_selectedHours ${_selectedHours == 1 ? 'hour' : 'hours'}',
                                key: const Key('duration-hours-label'),
                                style: SthavyaTheme.tabular(
                                  Theme.of(context).textTheme.titleLarge ??
                                      const TextStyle(),
                                ),
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            key: const Key('duration-increment'),
                            onPressed: _selectedHours < 12
                                ? () => _setHours(_selectedHours + 1)
                                : null,
                            icon: const Icon(LucideIcons.plus, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: SthavyaSpacing.md),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final h in _quickHours)
                            ChoiceChip(
                              showCheckmark: false,
                              selectedColor: t.primaryFill,
                              backgroundColor: t.sunken,
                              side: BorderSide.none,
                              label: Text(
                                '${h}h',
                                style: SthavyaTheme.tabular(
                                  Theme.of(context).textTheme.labelMedium ??
                                      const TextStyle(),
                                ).copyWith(
                                  color: _selectedHours == h
                                      ? t.primaryOnFill
                                      : t.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              selected: _selectedHours == h,
                              onSelected: (_) => _setHours(h),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SthavyaSpacing.md),
                SthavyaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bay specifications',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: SthavyaSpacing.md),
                      _SpecRow(label: 'Parking type', value: l.parkingType),
                      const SizedBox(height: 8),
                      _SpecRow(
                        label: 'Dimensions',
                        value:
                            '${l.lengthM.toStringAsFixed(1)} m × ${l.widthM.toStringAsFixed(1)} m',
                      ),
                      const SizedBox(height: 8),
                      _SpecRow(
                        label: 'Compatible vehicles',
                        value: l.vehicleTypes.join(', '),
                      ),
                      if (detail != null && detail.hours.isNotEmpty) ...[
                        const Divider(height: SthavyaSpacing.xl),
                        Text(
                          'Operating hours (${detail.timeZone})',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          detail.hours
                              .map(
                                (h) =>
                                    '${_weekdays[h.weekday] ?? h.weekday} ${h.opensAt}–${h.closesAt}',
                              )
                              .join(' · '),
                          style: SthavyaTheme.tabular(
                            Theme.of(context).textTheme.bodyMedium ??
                                const TextStyle(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: SthavyaSpacing.md),
                const SthavyaNoticeBanner(
                  message: 'Approximate location shown here. Exact address and access instructions are revealed only after booking confirmation.',
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: SthavyaColors.surface,
              border: Border(top: BorderSide(color: SthavyaColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(SthavyaSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '₹${(quotePaise / 100).toStringAsFixed(0)} estimated total',
                            style: SthavyaTheme.tabular(
                              Theme.of(context).textTheme.titleMedium ??
                                  const TextStyle(),
                            ),
                          ),
                          Text(
                            '₹${(hourlyPaise / 100).toStringAsFixed(0)}/hr × $_selectedHours ${_selectedHours == 1 ? 'hr' : 'hrs'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SthavyaSpacing.md),
                    FilledButton(
                      key: const Key('review-booking-cta'),
                      onPressed: !isAvailable
                          ? null
                          : () {
                              final bookingRepo = widget.bookingRepository;
                              if (bookingRepo == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Booking repository is not configured.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => BookingReviewScreen(
                                    repository: bookingRepo,
                                    listing: updatedListing,
                                    query: updatedQuery,
                                  ),
                                ),
                              );
                            },
                      child: Text(
                        isAvailable
                            ? 'Review booking'
                            : (freeAtLabel != null
                                ? 'Free at $freeAtLabel'
                                : 'Occupied'),
                      ),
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

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Text(
          value,
          style: SthavyaTheme.tabular(
            Theme.of(context).textTheme.titleSmall ?? const TextStyle(),
          ),
        ),
      ],
    );
  }
}
