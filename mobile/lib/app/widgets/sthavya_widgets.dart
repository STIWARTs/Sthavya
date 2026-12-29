import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';

/// Applies a calm fade + slight upward slide unless the user prefers reduced
/// motion.
extension SthavyaMotionX on Widget {
  Widget sthavyaFadeSlide(
    BuildContext context, {
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 240),
    double offsetY = 12,
  }) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return this;
    }
    return animate(delay: delay)
        .fadeIn(duration: duration, curve: Curves.easeOutCubic)
        .slideY(
          begin: offsetY / 100,
          end: 0,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
  }
}

class SthavyaBrandMark extends StatelessWidget {
  const SthavyaBrandMark({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/Sthavya_Logo_Transparent.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: 'STHAVYA logo',
    );
  }
}

class SthavyaCard extends StatelessWidget {
  const SthavyaCard({
    required this.child,
    this.padding = const EdgeInsets.all(SthavyaSpacing.lg),
    this.onTap,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SthavyaRadius.card),
      side: BorderSide(color: borderColor ?? SthavyaColors.border),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SthavyaRadius.card),
        boxShadow: SthavyaTheme.cardShadow,
      ),
      child: Material(
        color: SthavyaColors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

class SthavyaStatusBadge extends StatelessWidget {
  const SthavyaStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(status.toUpperCase());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(SthavyaRadius.pill),
        border: Border.all(color: style.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 13, color: style.foreground),
          const SizedBox(width: 5),
          Text(
            style.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: style.foreground,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  _BadgeStyle _styleFor(String normalized) => switch (normalized) {
    'APPROVED' || 'ACTIVE' || 'CONFIRMED' => const _BadgeStyle(
      label: 'Approved',
      icon: LucideIcons.circleCheck,
      foreground: SthavyaColors.success,
      background: SthavyaColors.successSoft,
      border: SthavyaColors.successBorder,
    ),
    'PENDING' || 'PENDING_REVIEW' => const _BadgeStyle(
      label: 'Pending review',
      icon: LucideIcons.clock,
      foreground: SthavyaColors.pending,
      background: SthavyaColors.pendingSoft,
      border: SthavyaColors.pendingBorder,
    ),
    'REJECTED' || 'CANCELLED' => const _BadgeStyle(
      label: 'Rejected',
      icon: LucideIcons.circleAlert,
      foreground: SthavyaColors.error,
      background: SthavyaColors.errorSoft,
      border: SthavyaColors.errorBorder,
    ),
    'SUSPENDED' => const _BadgeStyle(
      label: 'Suspended',
      icon: LucideIcons.shieldAlert,
      foreground: SthavyaColors.error,
      background: SthavyaColors.errorSoft,
      border: SthavyaColors.errorBorder,
    ),
    'PAUSED' => const _BadgeStyle(
      label: 'Paused',
      icon: LucideIcons.circlePause,
      foreground: SthavyaColors.neutral,
      background: SthavyaColors.neutralSoft,
      border: SthavyaColors.borderStrong,
    ),
    _ => const _BadgeStyle(
      label: 'Draft',
      icon: LucideIcons.filePenLine,
      foreground: SthavyaColors.neutral,
      background: SthavyaColors.neutralSoft,
      border: SthavyaColors.borderStrong,
    ),
  };
}

class _BadgeStyle {
  const _BadgeStyle({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;
  final Color border;
}

class SthavyaDemoBadge extends StatelessWidget {
  const SthavyaDemoBadge({this.label = 'DEMO', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SthavyaColors.surfaceMuted,
        borderRadius: BorderRadius.circular(SthavyaRadius.pill),
        border: Border.all(color: SthavyaColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            LucideIcons.info,
            size: 11,
            color: SthavyaColors.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: SthavyaColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class SthavyaNoticeBanner extends StatelessWidget {
  const SthavyaNoticeBanner({
    required this.message,
    this.isError = false,
    this.action,
    super.key,
  });

  final String message;
  final bool isError;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final foreground = isError ? SthavyaColors.error : SthavyaColors.primary;
    final background = isError
        ? SthavyaColors.errorSoft
        : SthavyaColors.primarySoft;
    final border = isError
        ? SthavyaColors.errorBorder
        : SthavyaColors.primaryBorder;

    return Container(
      padding: const EdgeInsets.all(SthavyaSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SthavyaRadius.button),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isError ? LucideIcons.circleAlert : LucideIcons.info,
              size: 18,
              color: foreground,
            ),
          ),
          const SizedBox(width: SthavyaSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w500),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: SthavyaSpacing.sm),
            action!,
          ],
        ],
      ),
    );
  }
}

class SthavyaEmptyState extends StatelessWidget {
  const SthavyaEmptyState({
    required this.title,
    required this.description,
    this.svgAsset = 'assets/svg/parking_empty.svg',
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.actionKey,
    super.key,
  });

  final String title;
  final String description;
  final String svgAsset;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    return SthavyaCard(
      padding: const EdgeInsets.symmetric(
        horizontal: SthavyaSpacing.xxl,
        vertical: SthavyaSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: SthavyaColors.surfaceMuted,
              borderRadius: BorderRadius.circular(SthavyaRadius.card),
              border: Border.all(color: SthavyaColors.border),
            ),
            child: const Icon(
              LucideIcons.carFront,
              size: 26,
              color: SthavyaColors.textSecondary,
            ),
          ),
          const SizedBox(height: SthavyaSpacing.md),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: SthavyaSpacing.sm),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: SthavyaSpacing.xl),
            FilledButton.icon(
              key: actionKey,
              onPressed: onAction,
              icon: Icon(actionIcon ?? LucideIcons.plus, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ).sthavyaFadeSlide(context);
  }
}

class SthavyaSearchBar extends StatefulWidget {
  const SthavyaSearchBar({
    required this.hintText,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onFilterTap,
    this.readOnly = false,
    this.onTap,
    this.activeFilterCount = 0,
    super.key,
  });

  final String hintText;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onFilterTap;
  final bool readOnly;
  final VoidCallback? onTap;
  final int activeFilterCount;

  @override
  State<SthavyaSearchBar> createState() => _SthavyaSearchBarState();
}

class _SthavyaSearchBarState extends State<SthavyaSearchBar> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  void _onFocusChange() => setState(() => _focused = _focusNode.hasFocus);

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller?.text.isNotEmpty ?? false;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: SthavyaColors.surface,
        borderRadius: BorderRadius.circular(SthavyaRadius.input),
        border: Border.all(
          color: _focused ? SthavyaColors.primary : SthavyaColors.borderStrong,
          width: _focused ? 1.6 : 1.0,
        ),
        boxShadow: [
          if (_focused)
            BoxShadow(
              color: SthavyaColors.primary.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 2),
            )
          else
            ...SthavyaTheme.cardShadow,
        ],
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 14, right: 8),
            child: Icon(
              LucideIcons.search,
              size: 19,
              color: SthavyaColors.textMuted,
            ),
          ),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              readOnly: widget.readOnly,
              onTap: widget.onTap,
              onChanged: (value) {
                setState(() {});
                widget.onChanged?.call(value);
              },
              onSubmitted: widget.onSubmitted,
              decoration: InputDecoration(
                hintText: widget.hintText,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (hasText && widget.controller != null)
            IconButton(
              tooltip: 'Clear search',
              icon: const Icon(
                LucideIcons.x,
                size: 17,
                color: SthavyaColors.textMuted,
              ),
              onPressed: () {
                widget.controller!.clear();
                setState(() {});
                widget.onChanged?.call('');
              },
            ),
          if (widget.onFilterTap != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                tooltip: 'Filters',
                onPressed: widget.onFilterTap,
                style: IconButton.styleFrom(
                  backgroundColor: widget.activeFilterCount > 0
                      ? SthavyaColors.primarySoft
                      : SthavyaColors.surfaceMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SthavyaRadius.sm),
                  ),
                ),
                icon: Badge(
                  isLabelVisible: widget.activeFilterCount > 0,
                  label: Text('${widget.activeFilterCount}'),
                  backgroundColor: SthavyaColors.primary,
                  child: Icon(
                    LucideIcons.slidersHorizontal,
                    size: 18,
                    color: widget.activeFilterCount > 0
                        ? SthavyaColors.primary
                        : SthavyaColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SthavyaStepHeader extends StatelessWidget {
  const SthavyaStepHeader({
    required this.currentStep,
    required this.totalSteps,
    required this.title,
    this.subtitle,
    super.key,
  });

  final int currentStep;
  final int totalSteps;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final progress = (currentStep / totalSteps).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Step $currentStep of $totalSteps',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: SthavyaColors.primary),
            ),
            const Spacer(),
            const SthavyaDemoBadge(label: 'DEMO draft'),
          ],
        ),
        const SizedBox(height: SthavyaSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(SthavyaRadius.pill),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: SthavyaColors.border),
                ),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeInOutCubic,
                  widthFactor: progress,
                  alignment: Alignment.centerLeft,
                  child: const ColoredBox(color: SthavyaColors.primary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: SthavyaSpacing.md),
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    );
  }
}
