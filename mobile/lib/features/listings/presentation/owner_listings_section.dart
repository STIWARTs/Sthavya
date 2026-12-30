import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:sthavya_mobile/features/listings/presentation/listing_draft_form_screen.dart';
import 'package:sthavya_mobile/features/listings/presentation/listing_draft_view_models.dart';

class OwnerListingsSection extends StatefulWidget {
  const OwnerListingsSection({
    required this.fullName,
    required this.repository,
    required this.onSwitchToDriver,
    this.compactHeader = false,
    super.key,
  });

  final String fullName;
  final ListingDraftRepository repository;
  final VoidCallback onSwitchToDriver;
  final bool compactHeader;

  @override
  State<OwnerListingsSection> createState() => _OwnerListingsSectionState();
}

class _OwnerListingsSectionState extends State<OwnerListingsSection> {
  late final OwnerListingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = OwnerListingsViewModel(widget.repository)..load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) {
        final drafts = _viewModel.drafts;
        final draftCount = drafts.where((d) => d.status == 'DRAFT').length;
        final reviewCount = drafts
            .where((d) => d.status == 'PENDING' || d.status == 'PENDING_REVIEW')
            .length;
        final liveCount = drafts
            .where((d) => d.status == 'APPROVED' || d.status == 'ACTIVE')
            .length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!widget.compactHeader)
                        Text(
                          'Hello, ${widget.fullName}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      Text(
                        widget.compactHeader
                            ? 'Your listings'
                            : 'Owner dashboard',
                        key: const Key('dashboard-title'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
                if (!widget.compactHeader)
                  OutlinedButton.icon(
                    key: const Key('switch-account-mode'),
                    onPressed: widget.onSwitchToDriver,
                    icon: const Icon(LucideIcons.repeat, size: 16),
                    label: const Text('Driver mode'),
                  ),
              ],
            ).sthavyaFadeSlide(context),
            if (!widget.compactHeader) ...[
              const SizedBox(height: SthavyaSpacing.md),
              _ListingSummaryStrip(
                draftCount: draftCount,
                pendingCount: reviewCount,
                approvedCount: liveCount,
              ).sthavyaFadeSlide(
                context,
                delay: const Duration(milliseconds: 50),
              ),
            ],
            const SizedBox(height: SthavyaSpacing.lg),
            Row(
              children: [
                Text(
                  widget.compactHeader ? 'Manage bays' : 'Your listings',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                FilledButton.icon(
                  key: const Key('add-listing'),
                  onPressed: _openNewDraft,
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Add listing'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SthavyaSpacing.md),
            if (_viewModel.isLoading)
              Expanded(child: _loadingSkeleton())
            else if (_viewModel.errorMessage case final message?)
              Expanded(
                child: Center(
                  child: SthavyaNoticeBanner(
                    message: message,
                    isError: true,
                    action: TextButton(
                      onPressed: _viewModel.load,
                      child: const Text('Retry'),
                    ),
                  ),
                ),
              )
            else if (drafts.isEmpty)
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.only(top: SthavyaSpacing.sm),
                    child: SthavyaEmptyState(
                      title: 'No listings yet',
                      description: 'Add a parking bay to create your first DEMO draft with location, dimensions and hours.',
                      actionLabel: 'Create first draft',
                      actionIcon: LucideIcons.plus,
                      onAction: _openNewDraft,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  color: SthavyaColors.primary,
                  onRefresh: _viewModel.load,
                  child: ListView.separated(
                    key: const Key('owner-listings'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: drafts.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: SthavyaSpacing.md),
                    itemBuilder: (context, index) =>
                        _listingCard(drafts[index], index),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _loadingSkeleton() {
    final fakeDrafts = List.generate(
      3,
      (index) => ListingDraft(
        id: 'skeleton-$index',
        title: 'DEMO Covered Parking Bay',
        locality: 'Civil Lines, Raipur',
        hourlyRatePaise: 3000,
        status: 'DRAFT',
        isDemo: true,
        minimumMinutes: 60,
        timeZone: 'Asia/Kolkata',
        vehicleTypes: const ['SEDAN'],
        hours: const [],
      ),
    );
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: fakeDrafts.length,
        separatorBuilder: (_, _) => const SizedBox(height: SthavyaSpacing.md),
        itemBuilder: (context, index) =>
            _listingCard(fakeDrafts[index], index, animate: false),
      ),
    );
  }

  Widget _listingCard(ListingDraft draft, int index, {bool animate = true}) {
    final editable = draft.status == 'DRAFT' || draft.status == 'REJECTED';
    final title = draft.title;
    final locality = draft.locality;
    final rateText = draft.hourlyRatePaise == null
        ? 'Rate not set'
        : '₹${(draft.hourlyRatePaise! / 100).toStringAsFixed(draft.hourlyRatePaise! % 100 == 0 ? 0 : 2)}/hr';

    final card = SthavyaCard(
      key: Key('listing-${draft.id}'),
      onTap: editable ? () => _openDraft(draft.id) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SthavyaStatusBadge(status: draft.status),
              const Spacer(),
              if (editable)
                const Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: SthavyaColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: SthavyaSpacing.md),
          Text(
            title == null || title.isEmpty ? 'Untitled draft' : title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                LucideIcons.mapPin,
                size: 14,
                color: SthavyaColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  locality == null || locality.isEmpty
                      ? 'Location not added yet'
                      : locality,
                  style: Theme.of(context).textTheme.bodyMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                rateText,
                style: SthavyaTheme.tabular(
                  Theme.of(context).textTheme.titleSmall ?? const TextStyle(),
                ).copyWith(color: SthavyaColors.primary),
              ),
            ],
          ),
          if (draft.vehicleTypes.isNotEmpty) ...[
            const SizedBox(height: SthavyaSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: draft.vehicleTypes
                  .map(
                    (type) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: SthavyaColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(SthavyaRadius.pill),
                      ),
                      child: Text(
                        _vehicleLabel(type),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: SthavyaColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );

    if (!animate) return card;
    final delayMs = (index * 40).clamp(0, 200);
    return card.sthavyaFadeSlide(
      context,
      delay: Duration(milliseconds: delayMs),
    );
  }

  String _vehicleLabel(String raw) => switch (raw) {
    'TWO_WHEELER' => 'Two-wheeler',
    'HATCHBACK' => 'Hatchback',
    'SEDAN' => 'Sedan',
    'SUV' => 'SUV',
    _ => raw,
  };

  Future<void> _openNewDraft() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ListingDraftFormScreen(repository: widget.repository),
      ),
    );
    if (saved == true) {
      await _viewModel.load();
    }
  }

  Future<void> _openDraft(String id) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ListingDraftFormScreen(
          repository: widget.repository,
          listingId: id,
        ),
      ),
    );
    if (saved == true) {
      await _viewModel.load();
    }
  }
}

class _ListingSummaryStrip extends StatelessWidget {
  const _ListingSummaryStrip({
    required this.draftCount,
    required this.pendingCount,
    required this.approvedCount,
  });

  final int draftCount;
  final int pendingCount;
  final int approvedCount;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(SthavyaRadius.card),
        border: Border.all(color: t.line),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryCell(
                label: 'Drafts',
                count: draftCount,
                dotColor: t.inkMuted,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: t.line),
            Expanded(
              child: _SummaryCell(
                label: 'Pending',
                count: pendingCount,
                dotColor: SthavyaColors.pending,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: t.line),
            Expanded(
              child: _SummaryCell(
                label: 'Approved',
                count: approvedCount,
                dotColor: SthavyaColors.success,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.count,
    required this.dotColor,
  });

  final String label;
  final int count;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final isZero = count == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: SthavyaTheme.tabular(
              Theme.of(context).textTheme.headlineMedium ?? const TextStyle(),
            ).copyWith(
              color: isZero ? t.inkMuted : t.ink,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isZero ? dotColor.withValues(alpha: 0.45) : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: t.inkSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
