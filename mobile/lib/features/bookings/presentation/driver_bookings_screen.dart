import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';

class DriverBookingsScreen extends StatefulWidget {
  const DriverBookingsScreen({
    required this.repository,
    this.onFindParking,
    super.key,
  });

  final BookingRepository repository;
  final VoidCallback? onFindParking;

  @override
  State<DriverBookingsScreen> createState() => _DriverBookingsScreenState();
}

class _DriverBookingsScreenState extends State<DriverBookingsScreen> {
  List<BookingRecord> _bookings = const [];
  bool _loading = true;
  bool _showPast = false;
  String? _error;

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
      final rows = await widget.repository.listDriverBookings();
      if (mounted) setState(() => _bookings = rows);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              "Couldn't load bookings. Check your connection and try again.",
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _bookings
        .where((b) => _showPast ? !b.isUpcoming : b.isUpcoming)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        SthavyaSpace.screenX,
        SthavyaSpace.s6,
        SthavyaSpace.screenX,
        SthavyaSpace.s8,
      ),
      children: [
        Text(
          'Bookings',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: SthavyaSpace.s2),
        SthavyaTabs(
          labels: const ['Upcoming', 'Past'],
          selectedIndex: _showPast ? 1 : 0,
          onChanged: (idx) => setState(() => _showPast = idx == 1),
        ),
        const SizedBox(height: SthavyaSpace.s4),
        if (_loading)
          Skeletonizer(
            enabled: true,
            child: Column(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  _BookingSkeletonCard(),
                  const SizedBox(height: SthavyaSpace.s3),
                ],
              ],
            ),
          )
        else if (_error case final msg?)
          SthavyaNoticeBanner(
            message: msg,
            isError: true,
            action: TextButton(
              onPressed: _load,
              child: const Text('Try again'),
            ),
          )
        else if (visible.isEmpty)
          SthavyaEmptyState(
            title: _showPast ? 'Nothing here yet' : 'No upcoming bookings',
            description: _showPast
                ? 'Completed and cancelled bookings show up here.'
                : 'Find a bay for your next trip.',
            actionLabel: _showPast ? null : 'Find parking',
            onAction: _showPast ? null : widget.onFindParking,
          )
        else
          ...visible.map(
            (booking) => Padding(
              padding: const EdgeInsets.only(bottom: SthavyaSpace.s3),
              child: _BookingTicketCard(
                booking: booking,
                onCancel: () => _confirmCancel(booking),
                onFindAnother: widget.onFindParking,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmCancel(BookingRecord booking) async {
    final t = SthavyaTokens.of(context);
    final controller = TextEditingController(text: 'Change of plans');
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          SthavyaSpace.screenX,
          0,
          SthavyaSpace.screenX,
          MediaQuery.of(ctx).viewInsets.bottom + SthavyaSpace.s6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cancel booking?',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'This releases the bay immediately. The booking stays in Past.',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                color: t.inkSoft,
              ),
            ),
            const SizedBox(height: SthavyaSpace.s4),
            Text(
              'Reason',
              style: Theme.of(ctx).textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('cancel-reason-input'),
              controller: controller,
            ),
            const SizedBox(height: SthavyaSpace.s5),
            FilledButton(
              key: const Key('confirm-cancel-btn'),
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: t.stop,
                foregroundColor: Colors.white,
              ),
              child: const Text('Cancel booking'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.repository.cancelBooking(
        booking.id,
        controller.text.trim().isEmpty
            ? 'Change of plans'
            : controller.text.trim(),
      );
      await _load();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.toString())));
      }
    }
  }
}

class _BookingTicketCard extends StatelessWidget {
  const _BookingTicketCard({
    required this.booking,
    required this.onCancel,
    this.onFindAnother,
  });

  final BookingRecord booking;
  final VoidCallback onCancel;
  final VoidCallback? onFindAnother;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final rawTitle = booking.listingTitle ?? 'Parking bay';
    final displayTitle = stripDemoPrefix(rawTitle);
    final isToday = isSameIstDay(booking.startAt, DateTime.now());
    final statusUpper = booking.status.toUpperCase();
    final isDeclined = statusUpper == 'REJECTED';
    final isPending = statusUpper == 'PENDING';
    final isConfirmed = statusUpper == 'CONFIRMED';

    return SthavyaCard(
      key: Key('booking-card-${booking.id}'),
      padding: const EdgeInsets.all(SthavyaSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TicketDateBlock(date: booking.startAt, highlight: isToday),
              const SizedBox(width: SthavyaSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            displayTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (booking.isDemo) ...[
                          const SizedBox(width: 8),
                          const SthavyaDemoBadge(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      booking.locality ?? 'Raipur',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                formatIstTimeRange(
                                  booking.startAt,
                                  booking.endAt,
                                ),
                                style: SthavyaTheme.tabular(
                                  Theme.of(context).textTheme.bodyLarge ??
                                      const TextStyle(),
                                ),
                              ),
                              Text(
                                formatDurationLabel(
                                  booking.startAt,
                                  booking.endAt,
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatRupees(booking.amountPaise),
                          style: sthavyaPrice(t.ink),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SthavyaSpace.s3),
          Divider(height: 1, color: t.line),
          const SizedBox(height: SthavyaSpace.s3),
          if (isConfirmed)
            Row(
              children: [
                SthavyaStatusBadge(status: booking.status),
                const Spacer(),
                OutlinedButton(
                  key: Key('cancel-booking-${booking.id}'),
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Cancel'),
                ),
              ],
            )
          else if (isPending)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SthavyaStatusBadge(
                  status: booking.status,
                  labelOverride: 'Waiting for owner',
                ),
                const SizedBox(height: 6),
                Text(
                  'Waiting for the owner to respond.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: SthavyaSpace.s3),
                OutlinedButton(
                  key: Key('cancel-booking-${booking.id}'),
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Cancel request'),
                ),
              ],
            )
          else if (isDeclined)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SthavyaStatusBadge(status: booking.status),
                const SizedBox(height: 6),
                Text(
                  booking.cancellationReason?.trim().isNotEmpty == true
                      ? booking.cancellationReason!
                      : 'The owner declined this request. No payment was taken.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (onFindAnother != null) ...[
                  const SizedBox(height: SthavyaSpace.s3),
                  OutlinedButton.icon(
                    onPressed: onFindAnother,
                    icon: const Icon(LucideIcons.search, size: 16),
                    label: const Text('Find another bay'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                  ),
                ],
              ],
            )
          else
            SthavyaStatusBadge(status: booking.status),
        ],
      ),
    );
  }
}

class _BookingSkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SthavyaCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 64,
            decoration: BoxDecoration(
              color: SthavyaColors.surfaceMuted,
              borderRadius: BorderRadius.circular(SthavyaRadius.plate),
            ),
          ),
          const SizedBox(width: SthavyaSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Civil Lines covered bay',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Civil Lines, Raipur',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  '10 AM–12 PM  ₹60',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
