import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/presentation/booking_review_screen.dart';
import 'package:sthavya_mobile/features/discovery/data/discovery_repository.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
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
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final detail = _detail;
    final quotePaise = detail?.quoteAmountPaise ?? l.quoteAmountPaise;
    final hourlyPaise = detail?.hourlyRatePaise ?? l.hourlyRatePaise;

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
                      Container(
                        height: 150,
                        decoration: const BoxDecoration(
                          color: SthavyaColors.primarySoft,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(SthavyaRadius.card),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: SvgPicture.asset(
                          'assets/svg/parking_empty.svg',
                          width: 170,
                          height: 110,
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
                                if (l.isDemo) const SthavyaDemoBadge(),
                                const SthavyaStatusBadge(status: 'APPROVED'),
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
                            '₹${(hourlyPaise / 100).toStringAsFixed(0)}/hr · Demo, no payment',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: SthavyaSpacing.md),
                    FilledButton(
                      key: const Key('review-booking-cta'),
                      onPressed: () {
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
                              listing: widget.listing,
                              query: widget.query,
                            ),
                          ),
                        );
                      },
                      child: const Text('Review booking'),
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
