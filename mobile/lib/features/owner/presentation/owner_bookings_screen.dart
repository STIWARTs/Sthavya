import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_avatar.dart';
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
  static const _statusFilters = <({String? value, String label})>[
    (value: null, label: 'All'),
    (value: 'CONFIRMED', label: 'Confirmed'),
    (value: 'CHECKED_IN', label: 'Checked in'),
    (value: 'COMPLETED', label: 'Completed'),
    (value: 'CANCELLED', label: 'Cancelled'),
  ];

  List<BookingRecord> _bookings = const [];
  String? _statusFilter;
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

  List<BookingRecord> get _filteredBookings {
    final filter = _statusFilter;
    if (filter == null) return _bookings;
    return _bookings.where((b) => b.status == filter).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final visible = _filteredBookings;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        children: [
          Text(
            'Owner bookings',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'View driver details, verify arrival by booking reference, and complete checkout.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: SthavyaSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in _statusFilters) ...[
                  ChoiceChip(
                    key: Key('owner-filter-${filter.value ?? 'ALL'}'),
                    label: Text(filter.label),
                    selected: _statusFilter == filter.value,
                    selectedColor: t.primaryFill,
                    labelStyle: TextStyle(
                      color: _statusFilter == filter.value
                          ? t.primaryOnFill
                          : t.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) =>
                        setState(() => _statusFilter = filter.value),
                  ),
                  const SizedBox(width: SthavyaSpacing.sm),
                ],
              ],
            ),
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
                      'Covered Bay',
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
          else if (visible.isEmpty)
            SthavyaEmptyState(
              title: _statusFilter == null
                  ? 'No reservations yet'
                  : 'No matching bookings',
              description: _statusFilter == null
                  ? 'Approved listings will receive driver bookings here for check-in and checkout.'
                  : 'Try switching the status filter to view other reservations.',
            )
          else
            ...visible.map(
              (booking) => Padding(
                padding: const EdgeInsets.only(bottom: SthavyaSpacing.md),
                child: _OwnerBookingCard(
                  booking: booking,
                  onOpenDetails: () => _openDetailsSheet(booking),
                  onCheckIn: () => _openCheckInSheet(booking),
                  onComplete: () => _complete(booking),
                  onMarkNoShow: () => _markNoShow(booking),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openDetailsSheet(BookingRecord booking) async {
    final t = SthavyaTokens.of(context);
    final driverLabel = (booking.driverName?.trim().isNotEmpty ?? false)
        ? booking.driverName!.trim()
        : 'Driver';
    final phone = booking.driverPhone?.trim();
    final email = booking.driverEmail?.trim();
    final durationHours = booking.endAt.difference(booking.startAt).inMinutes / 60;
    final durationText = durationHours == durationHours.roundToDouble()
        ? '${durationHours.round()} hr${durationHours.round() == 1 ? '' : 's'}'
        : '${durationHours.toStringAsFixed(1)} hrs';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: t.surface,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SthavyaStatusBadge(status: booking.status),
                  const Spacer(),
                  Text(
                    '₹${(booking.amountPaise / 100).toStringAsFixed(0)}',
                    style: SthavyaTheme.tabular(
                      Theme.of(ctx).textTheme.headlineSmall ?? const TextStyle(),
                    ).copyWith(color: t.primaryFill),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.md),
              Text(
                booking.listingTitle ?? 'Parking Bay',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                booking.locality ?? 'Raipur',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: t.inkMuted),
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              _DetailSectionCard(
                title: 'Driver details',
                children: [
                  Row(
                    children: [
                      SthavyaAvatar(
                        avatarKey: booking.driverAvatarKey,
                        seed: booking.driverEmail ?? booking.driverName ?? booking.id,
                        radius: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              driverLabel,
                              style: Theme.of(ctx).textTheme.titleMedium,
                            ),
                            Text(
                              _prettyVehicle(booking.vehicleType),
                              style: Theme.of(ctx)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: t.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (phone != null && phone.isNotEmpty)
                    _DetailRow(
                      icon: LucideIcons.phone,
                      label: 'Phone',
                      value: phone,
                      onCopy: () => _copyValue(ctx, phone, 'Phone number copied'),
                    ),
                  if (email != null && email.isNotEmpty)
                    _DetailRow(
                      icon: LucideIcons.mail,
                      label: 'Email',
                      value: email,
                      onCopy: () => _copyValue(ctx, email, 'Email copied'),
                    ),
                  if ((phone == null || phone.isEmpty) &&
                      (email == null || email.isEmpty))
                    Text(
                      'No phone or email shared by this driver yet.',
                      style: Theme.of(ctx)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: t.inkMuted),
                    ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.md),
              _DetailSectionCard(
                title: 'Booking schedule',
                children: [
                  _DetailRow(
                    icon: LucideIcons.calendar,
                    label: 'Start (IST)',
                    value: _formatIstDateTime(booking.startAt),
                  ),
                  _DetailRow(
                    icon: LucideIcons.clock,
                    label: 'End (IST)',
                    value: _formatIstDateTime(booking.endAt),
                  ),
                  _DetailRow(
                    icon: LucideIcons.timer,
                    label: 'Duration',
                    value: durationText,
                  ),
                  _DetailRow(
                    icon: LucideIcons.hash,
                    label: 'Reference',
                    value: booking.bookingCode,
                    onCopy: () => _copyValue(
                      ctx,
                      booking.bookingCode,
                      'Booking reference copied',
                    ),
                  ),
                  if (booking.cancellationReason != null &&
                      booking.cancellationReason!.trim().isNotEmpty)
                    _DetailRow(
                      icon: LucideIcons.info,
                      label: 'Cancellation reason',
                      value: booking.cancellationReason!.trim(),
                    ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              if (booking.status == 'CONFIRMED') ...[
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openCheckInSheet(booking);
                  },
                  icon: const Icon(LucideIcons.scanLine, size: 16),
                  label: const Text('Check in driver'),
                ),
                if (booking.endAt.isBefore(DateTime.now())) ...[
                  const SizedBox(height: SthavyaSpacing.sm),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _markNoShow(booking);
                    },
                    child: const Text('Mark no-show'),
                  ),
                ],
              ] else if (booking.status == 'CHECKED_IN')
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _complete(booking);
                  },
                  icon: const Icon(LucideIcons.circleCheck, size: 16),
                  label: const Text('Complete checkout'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copyValue(
    BuildContext context,
    String value,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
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

class _OwnerBookingCard extends StatelessWidget {
  const _OwnerBookingCard({
    required this.booking,
    required this.onOpenDetails,
    required this.onCheckIn,
    required this.onComplete,
    required this.onMarkNoShow,
  });

  final BookingRecord booking;
  final VoidCallback onOpenDetails;
  final VoidCallback onCheckIn;
  final VoidCallback onComplete;
  final VoidCallback onMarkNoShow;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final driverName = (booking.driverName?.trim().isNotEmpty ?? false)
        ? booking.driverName!.trim()
        : 'Driver';
    final contact = (booking.driverPhone?.trim().isNotEmpty ?? false)
        ? booking.driverPhone!.trim()
        : (booking.driverEmail?.trim().isNotEmpty ?? false)
            ? booking.driverEmail!.trim()
            : null;

    return SthavyaCard(
      key: Key('owner-booking-${booking.id}'),
      onTap: onOpenDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SthavyaStatusBadge(status: booking.status),
              const Spacer(),
              Text(
                '₹${(booking.amountPaise / 100).toStringAsFixed(0)}',
                style: SthavyaTheme.tabular(
                  Theme.of(context).textTheme.titleMedium ?? const TextStyle(),
                ).copyWith(color: t.primaryFill),
              ),
            ],
          ),
          const SizedBox(height: SthavyaSpacing.md),
          Text(
            booking.listingTitle ?? 'Parking Bay',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${_prettyVehicle(booking.vehicleType)} · ${booking.locality ?? 'Raipur'}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(LucideIcons.clock, size: 14, color: t.inkMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _formatIstWindow(booking.startAt, booking.endAt),
                  style: SthavyaTheme.tabular(
                    Theme.of(context).textTheme.bodySmall ?? const TextStyle(),
                  ).copyWith(color: t.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: SthavyaSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.sunken,
              borderRadius: BorderRadius.circular(SthavyaRadius.surface),
              border: Border.all(color: t.line),
            ),
            child: Row(
              children: [
                SthavyaAvatar(
                  avatarKey: booking.driverAvatarKey,
                  seed: booking.driverEmail ?? booking.driverName ?? booking.id,
                  radius: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driverName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (contact != null)
                        Text(
                          contact,
                          style: SthavyaTheme.tabular(
                            Theme.of(context).textTheme.bodySmall ??
                                const TextStyle(),
                          ).copyWith(color: t.inkMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 16, color: t.inkMuted),
              ],
            ),
          ),
          const SizedBox(height: SthavyaSpacing.md),
          Wrap(
            spacing: SthavyaSpacing.sm,
            runSpacing: SthavyaSpacing.sm,
            children: [
              OutlinedButton.icon(
                key: Key('driver-details-${booking.id}'),
                onPressed: onOpenDetails,
                icon: const Icon(LucideIcons.user, size: 16),
                label: const Text('Driver details'),
              ),
              if (booking.status == 'CONFIRMED')
                FilledButton.icon(
                  key: Key('check-in-${booking.id}'),
                  onPressed: onCheckIn,
                  icon: const Icon(LucideIcons.scanLine, size: 16),
                  label: const Text('Check in'),
                ),
              if (booking.status == 'CHECKED_IN')
                FilledButton.icon(
                  key: Key('complete-${booking.id}'),
                  onPressed: onComplete,
                  icon: const Icon(LucideIcons.circleCheck, size: 16),
                  label: const Text('Complete checkout'),
                ),
              if (booking.status == 'CONFIRMED' &&
                  booking.endAt.isBefore(DateTime.now()))
                OutlinedButton(
                  key: Key('no-show-${booking.id}'),
                  onPressed: onMarkNoShow,
                  child: const Text('Mark no-show'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.sunken,
        borderRadius: BorderRadius.circular(SthavyaRadius.surface),
        border: Border.all(color: t.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onCopy,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: t.inkMuted),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: t.inkMuted),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: SthavyaTheme.tabular(
                  Theme.of(context).textTheme.bodyMedium ?? const TextStyle(),
                ).copyWith(color: t.ink, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        if (onCopy != null)
          IconButton(
            tooltip: 'Copy $label',
            icon: Icon(LucideIcons.copy, size: 16, color: t.primaryFill),
            visualDensity: VisualDensity.compact,
            onPressed: onCopy,
          ),
      ],
    );
  }
}

String _prettyVehicle(String raw) {
  switch (raw) {
    case 'TWO_WHEELER':
      return '2-wheeler';
    case 'HATCHBACK':
      return 'Hatchback';
    case 'SEDAN':
      return 'Sedan';
    case 'SUV':
      return 'SUV';
    default:
      return raw;
  }
}

String _formatIstDateTime(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final ist = dt.toUtc().add(const Duration(hours: 5, minutes: 30));
  final hour24 = ist.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = ist.minute.toString().padLeft(2, '0');
  return '${ist.day} ${months[ist.month - 1]}, $hour12:$minute $period';
}

String _formatIstWindow(DateTime start, DateTime end) {
  return '${_formatIstDateTime(start)} – ${_formatIstDateTime(end)} IST';
}
