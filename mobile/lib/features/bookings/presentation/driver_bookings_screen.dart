import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/data/booking_repository.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';

class DriverBookingsScreen extends StatefulWidget {
  const DriverBookingsScreen({required this.repository, super.key});

  final BookingRepository repository;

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
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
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
      padding: const EdgeInsets.all(SthavyaSpacing.lg),
      children: [
        Text(
          'Your bookings',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Upcoming and past demo reservations.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: SthavyaSpacing.lg),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Upcoming')),
            ButtonSegment(value: true, label: Text('Past')),
          ],
          selected: {_showPast},
          onSelectionChanged: (sel) => setState(() => _showPast = sel.first),
        ),
        const SizedBox(height: SthavyaSpacing.lg),
        if (_loading)
          Skeletonizer(
            enabled: true,
            child: SthavyaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DEMO Covered Bay',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Civil Lines · ₹60',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else if (_error case final msg?)
          SthavyaNoticeBanner(
            message: msg,
            isError: true,
            action: TextButton(onPressed: _load, child: const Text('Retry')),
          )
        else if (visible.isEmpty)
          SthavyaEmptyState(
            title: _showPast ? 'No past bookings' : 'No upcoming bookings',
            description: 'Search Raipur DEMO bays to reserve a parking slot.',
          )
        else
          ...visible.map(
            (booking) => Padding(
              padding: const EdgeInsets.only(bottom: SthavyaSpacing.md),
              child: SthavyaCard(
                key: Key('booking-card-${booking.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SthavyaStatusBadge(status: booking.status),
                        const SizedBox(width: 8),
                        if (booking.isDemo) const SthavyaDemoBadge(),
                        const Spacer(),
                        Text(
                          '₹${(booking.amountPaise / 100).toStringAsFixed(0)}',
                          style: SthavyaTheme.tabular(
                            Theme.of(context).textTheme.titleMedium ??
                                const TextStyle(),
                          ).copyWith(color: SthavyaColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: SthavyaSpacing.md),
                    Text(
                      booking.listingTitle ?? 'DEMO Parking Bay',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.locality ?? 'Raipur',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (booking.status == 'CONFIRMED') ...[
                      const SizedBox(height: SthavyaSpacing.md),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          key: Key('cancel-booking-${booking.id}'),
                          onPressed: () => _confirmCancel(booking),
                          icon: const Icon(LucideIcons.circleX, size: 16),
                          label: const Text('Cancel booking'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmCancel(BookingRecord booking) async {
    final controller = TextEditingController(text: 'Change of plans');
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cancel booking?',
              style: Theme.of(ctx).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'This releases the reserved bay immediately. The booking stays visible in history.',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
            const SizedBox(height: SthavyaSpacing.md),
            TextField(
              key: const Key('cancel-reason-input'),
              controller: controller,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
            const SizedBox(height: SthavyaSpacing.lg),
            FilledButton(
              key: const Key('confirm-cancel-btn'),
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: SthavyaColors.error,
              ),
              child: const Text('Confirm cancellation'),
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
