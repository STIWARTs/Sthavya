import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/bookings/domain/booking_models.dart';
import 'package:sthavya_mobile/features/owner/data/owner_operations_repository.dart';

class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({required this.repository, super.key});

  final OwnerOperationsRepository repository;

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> {
  List<BookingRecord> _bookings = const [];
  bool _loading = true;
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
      final rows = await widget.repository.listOwnerBookings();
      if (mounted) setState(() => _bookings = rows);
    } catch (err) {
      if (mounted) setState(() => _error = err.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(SthavyaSpacing.lg),
      children: [
        Text(
          'Owner bookings',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Verify driver arrival by booking reference and complete checkout.',
          style: Theme.of(context).textTheme.bodyMedium,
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
                    'CONFIRMED · ₹60',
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
        else if (_bookings.isEmpty)
          const SthavyaEmptyState(
            title: 'No reservations yet',
            description: 'Approved listings will receive driver bookings here for check-in and checkout.',
          )
        else
          ..._bookings.map(
            (booking) => Padding(
              padding: const EdgeInsets.only(bottom: SthavyaSpacing.md),
              child: SthavyaCard(
                key: Key('owner-booking-${booking.id}'),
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
                      '${booking.vehicleType} · ${booking.locality ?? 'Raipur'}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: SthavyaSpacing.md),
                    Wrap(
                      spacing: SthavyaSpacing.sm,
                      runSpacing: SthavyaSpacing.sm,
                      children: [
                        if (booking.status == 'CONFIRMED')
                          FilledButton.icon(
                            key: Key('check-in-${booking.id}'),
                            onPressed: () => _openCheckInSheet(booking),
                            icon: const Icon(LucideIcons.scanLine, size: 16),
                            label: const Text('Check in'),
                          ),
                        if (booking.status == 'CHECKED_IN')
                          FilledButton.icon(
                            key: Key('complete-${booking.id}'),
                            onPressed: () => _complete(booking),
                            icon: const Icon(LucideIcons.circleCheck, size: 16),
                            label: const Text('Complete checkout'),
                          ),
                        if (booking.status == 'CONFIRMED' &&
                            booking.endAt.isBefore(DateTime.now()))
                          OutlinedButton(
                            key: Key('no-show-${booking.id}'),
                            onPressed: () => _markNoShow(booking),
                            child: const Text('Mark no-show'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _openCheckInSheet(BookingRecord booking) async {
    final controller = TextEditingController();
    String? sheetError;

    final checkedIn = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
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
                'Check in driver',
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Enter the booking reference shown on the driver’s confirmation screen.',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              TextField(
                key: const Key('check-in-code-input'),
                controller: controller,
                decoration: InputDecoration(
                  labelText: 'Booking reference',
                  errorText: sheetError,
                ),
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              FilledButton(
                key: const Key('confirm-check-in-btn'),
                onPressed: () async {
                  final code = controller.text.trim();
                  if (code.isEmpty) {
                    setSheetState(
                      () => sheetError = 'Enter the booking reference.',
                    );
                    return;
                  }
                  try {
                    await widget.repository.checkInBooking(
                      bookingId: booking.id,
                      bookingCode: code,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } catch (err) {
                    setSheetState(() => sheetError = err.toString());
                  }
                },
                child: const Text('Confirm check-in'),
              ),
            ],
          ),
        ),
      ),
    );
    if (checkedIn == true) await _load();
  }

  Future<void> _complete(BookingRecord booking) async {
    try {
      await widget.repository.completeBooking(booking.id);
      await _load();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.toString())));
      }
    }
  }

  Future<void> _markNoShow(BookingRecord booking) async {
    try {
      await widget.repository.markNoShow(booking.id);
      await _load();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.toString())));
      }
    }
  }
}
