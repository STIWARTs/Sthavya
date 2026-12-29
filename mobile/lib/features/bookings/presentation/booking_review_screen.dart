import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';
import 'package:sthavya_mobile/features/discovery/domain/discovery_models.dart';

class BookingReviewScreen extends StatefulWidget {
  const BookingReviewScreen({
    required this.repository,
    required this.listing,
    required this.query,
    super.key,
  });

  final BookingRepository repository;
  final DiscoveryListing listing;
  final DiscoveryQuery query;

  @override
  State<BookingReviewScreen> createState() => _BookingReviewScreenState();
}

class _BookingReviewScreenState extends State<BookingReviewScreen> {
  final String _requestId = generateRequestUuid();
  BookingRecord? _confirmed;
  BookingException? _bookingError;
  bool _submitting = false;

  Future<void> _confirm() async {
    setState(() {
      _submitting = true;
      _bookingError = null;
    });
    try {
      final created = await widget.repository.createBooking(
        CreateBookingRequest(
          requestId: _requestId,
          listingId: widget.listing.id,
          startAt: widget.query.startAt,
          endAt: widget.query.endAt,
          vehicleType: widget.query.vehicleType,
          expectedAmountPaise: widget.listing.quoteAmountPaise,
        ),
      );
      if (mounted) {
        setState(() => _confirmed = created);
      }
    } on BookingException catch (err) {
      if (mounted) {
        setState(() => _bookingError = err);
      }
    } catch (err) {
      if (mounted) {
        setState(
          () => _bookingError = BookingException(
            status: 500,
            code: 'REQUEST_FAILED',
            message: err.toString(),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = _confirmed;
    if (confirmed != null) {
      return _BookingSuccessView(
        booking: confirmed,
        listingTitle: widget.listing.title,
      );
    }

    final l = widget.listing;
    final err = _bookingError;

    return Scaffold(
      appBar: AppBar(title: const Text('Review booking')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(SthavyaSpacing.lg),
              children: [
                SthavyaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SthavyaDemoBadge(label: 'DEMO booking'),
                      const SizedBox(height: SthavyaSpacing.md),
                      Text(
                        l.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.locality,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Divider(height: SthavyaSpacing.xl),
                      _Row('Vehicle', widget.query.vehicleType),
                      const SizedBox(height: 8),
                      _Row('Window', _formatWindow()),
                      const SizedBox(height: 8),
                      _Row(
                        'Hourly rate',
                        '₹${(l.hourlyRatePaise / 100).toStringAsFixed(0)}/hr',
                      ),
                      const Divider(height: SthavyaSpacing.xl),
                      Row(
                        children: [
                          Text(
                            'Estimated total',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          Text(
                            '₹${(l.quoteAmountPaise / 100).toStringAsFixed(0)}',
                            style: SthavyaTheme.tabular(
                              Theme.of(context).textTheme.headlineSmall ??
                                  const TextStyle(),
                            ).copyWith(color: SthavyaColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Demo booking — no payment collected.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ).sthavyaFadeSlide(context),
                if (err != null) ...[
                  const SizedBox(height: SthavyaSpacing.md),
                  SthavyaNoticeBanner(
                    key: const Key('booking-error-banner'),
                    isError: true,
                    message: err.message,
                  ),
                  if (err.code == 'SLOT_UNAVAILABLE') ...[
                    const SizedBox(height: SthavyaSpacing.sm),
                    OutlinedButton(
                      key: const Key('see-other-parking-btn'),
                      onPressed: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                      child: const Text('See other parking'),
                    ),
                  ],
                ],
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
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('confirm-booking-btn'),
                    onPressed: _submitting ? null : _confirm,
                    child: _submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            err != null ? 'Retry booking' : 'Confirm booking',
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatWindow() {
    String fmt(DateTime d) {
      final ist = d.toUtc().add(const Duration(hours: 5, minutes: 30));
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(ist.day)}/${two(ist.month)} ${two(ist.hour)}:${two(ist.minute)}';
    }

    return '${fmt(widget.query.startAt)} – ${fmt(widget.query.endAt)} IST';
  }
}

class _BookingSuccessView extends StatelessWidget {
  const _BookingSuccessView({
    required this.booking,
    required this.listingTitle,
  });

  final BookingRecord booking;
  final String listingTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking confirmed')),
      body: ListView(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        children: [
          SthavyaCard(
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: SthavyaColors.successSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.circleCheck,
                    size: 30,
                    color: SthavyaColors.success,
                  ),
                ),
                const SizedBox(height: SthavyaSpacing.md),
                Text(
                  'Booking confirmed',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Demo booking — no payment collected.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: SthavyaSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SthavyaRadius.card),
                    border: Border.all(color: SthavyaColors.border),
                  ),
                  child: QrImageView(
                    key: const Key('booking-qr'),
                    data: booking.bookingCode,
                    size: 168,
                  ),
                ),
                const SizedBox(height: SthavyaSpacing.md),
                Text(
                  listingTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                SelectableText(
                  booking.bookingCode,
                  key: const Key('booking-reference-code'),
                  style: SthavyaTheme.tabular(
                    Theme.of(context).textTheme.bodySmall ?? const TextStyle(),
                  ),
                ),
              ],
            ),
          ).sthavyaFadeSlide(context),
          const SizedBox(height: SthavyaSpacing.lg),
          FilledButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text('Back to dashboard'),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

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
