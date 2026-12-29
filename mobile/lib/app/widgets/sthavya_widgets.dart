import 'dart:ui' as ui;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';

/// Strip leading `DEMO ` prefix for display when a DEMO stamp is rendered
/// beside the heading (section 5.3).
String stripDemoPrefix(String title) {
  final trimmed = title.trim();
  if (trimmed.toUpperCase().startsWith('DEMO ')) {
    return trimmed.substring(5).trim();
  }
  return trimmed;
}

/// Format integer paise using Indian digit grouping (`en_IN`).
/// Hides paise unless non-zero (section 9).
String formatRupees(int paise) {
  final rupees = paise ~/ 100;
  final rem = (paise.abs() % 100);
  final s = rupees.abs().toString();
  final sign = paise < 0 ? '-' : '';
  String grouped;
  if (s.length <= 3) {
    grouped = s;
  } else {
    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < rest.length; i++) {
      final posFromRight = rest.length - i;
      buf.write(rest[i]);
      if (posFromRight > 1 && posFromRight % 2 == 1) {
        buf.write(',');
      }
    }
    grouped = '${buf.toString()},$lastThree';
  }
  if (rem == 0) return '$sign₹$grouped';
  return '$sign₹$grouped.${rem.toString().padLeft(2, '0')}';
}

/// Convert UTC/local instant to Asia/Kolkata (+05:30).
DateTime toIst(DateTime dt) =>
    dt.toUtc().add(const Duration(hours: 5, minutes: 30));

const _monthAbbr = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _dayAbbr = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String formatIstTime(DateTime dt) {
  final ist = toIst(dt);
  final hour24 = ist.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  if (ist.minute == 0) return '$hour12 $period';
  return '$hour12:${ist.minute.toString().padLeft(2, '0')} $period';
}

String formatIstDayLabel(DateTime dt) {
  final ist = toIst(dt);
  final nowIst = toIst(DateTime.now());
  if (ist.year == nowIst.year &&
      ist.month == nowIst.month &&
      ist.day == nowIst.day) {
    return 'Today';
  }
  final tomIst = nowIst.add(const Duration(days: 1));
  if (ist.year == tomIst.year &&
      ist.month == tomIst.month &&
      ist.day == tomIst.day) {
    return 'Tomorrow';
  }
  return '${_dayAbbr[ist.weekday - 1]} ${ist.day} ${_monthAbbr[ist.month - 1]}';
}

String formatIstWindow(DateTime start, DateTime end) {
  final day = formatIstDayLabel(start);
  return '$day, ${formatIstTime(start)}–${formatIstTime(end)}';
}

String formatIstTimeRange(DateTime start, DateTime end) =>
    '${formatIstTime(start)}–${formatIstTime(end)}';

String formatDurationLabel(DateTime start, DateTime end) {
  final mins = end.difference(start).inMinutes;
  if (mins <= 0) return '0 min';
  if (mins < 60) return '$mins min';
  final hrs = mins ~/ 60;
  final rem = mins % 60;
  if (rem == 0) return hrs == 1 ? '1 hour' : '$hrs hours';
  return '${hrs}h ${rem}m';
}

String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

bool isSameIstDay(DateTime a, DateTime b) {
  final ia = toIst(a);
  final ib = toIst(b);
  return ia.year == ib.year && ia.month == ib.month && ia.day == ib.day;
}

/// No-op motion helper kept for source compatibility. Section 4.9 bans
/// decorative fade-and-slide-up entrances on list items and sections.
extension SthavyaMotionX on Widget {
  Widget sthavyaFadeSlide(
    BuildContext context, {
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 180),
    double offsetY = 0,
  }) => this;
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

/// Painted bay-line active indicator (3dp tall, 24dp wide, kerb yellow).
class BayLine extends StatelessWidget {
  const BayLine({this.width = 24, this.height = 3, super.key});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: t.kerb,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
  }
}

/// Dashed border painter for the DEMO stamp and empty photo slots (section 5.3).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    required this.color,
    this.radius = SthavyaRadius.plate,
    this.strokeWidth = 1.0,
    this.dashWidth = 4.0,
    this.dashGap = 3.0,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset(strokeWidth / 2, strokeWidth / 2) &
          Size(size.width - strokeWidth, size.height - strokeWidth),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + dashWidth).clamp(0.0, metric.length);
        dashed.addPath(metric.extractPath(dist, next), Offset.zero);
        dist += dashWidth + dashGap;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color ||
      radius != oldDelegate.radius ||
      strokeWidth != oldDelegate.strokeWidth;
}

/// Signature DEMO stamp: 24dp tall, plate radius, dashed 1dp outline (section 5.3).
class SthavyaDemoBadge extends StatelessWidget {
  const SthavyaDemoBadge({this.label = 'DEMO', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return CustomPaint(
      painter: DashedBorderPainter(
        color: t.inkMuted,
        radius: SthavyaRadius.plate,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: t.inkSoft,
            fontSize: 12,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

/// Flat surface container on canvas (no border, no shadow per section 4.7).
class SthavyaCard extends StatelessWidget {
  const SthavyaCard({
    required this.child,
    this.padding = const EdgeInsets.all(SthavyaSpace.s4),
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
    final t = SthavyaTokens.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SthavyaRadius.surface),
      side: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!),
    );
    return Material(
      color: t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Grouped list container: one surface block with inset hairline dividers (section 6).
class ListGroup extends StatelessWidget {
  const ListGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Material(
      color: t.surface,
      borderRadius: BorderRadius.circular(SthavyaRadius.surface),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 52, color: t.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Status pill (section 6): 24dp tall, plate radius, leading 12dp icon.
class SthavyaStatusBadge extends StatelessWidget {
  const SthavyaStatusBadge({
    required this.status,
    this.labelOverride,
    super.key,
  });

  final String status;
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final style = _styleFor(status.toUpperCase(), t);
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(SthavyaRadius.plate),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 12, color: style.foreground),
          const SizedBox(width: 5),
          Text(
            labelOverride ?? style.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: style.foreground,
              fontSize: 12,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  _BadgeStyle _styleFor(String normalized, SthavyaTokens t) => switch (normalized) {
    'CONFIRMED' || 'APPROVED' || 'ACTIVE' => _BadgeStyle(
      label: normalized == 'CONFIRMED' ? 'Confirmed' : 'Approved',
      icon: LucideIcons.circleCheck,
      foreground: t.go,
      background: t.goSoft,
    ),
    'CHECKED_IN' => _BadgeStyle(
      label: 'Checked in',
      icon: LucideIcons.carFront,
      foreground: t.route,
      background: t.sunken,
    ),
    'PENDING' || 'PENDING_REVIEW' => _BadgeStyle(
      label: 'In review',
      icon: LucideIcons.clock,
      foreground: t.kerbInk,
      background: t.kerbSoft,
    ),
    'REJECTED' => _BadgeStyle(
      label: 'Declined',
      icon: LucideIcons.circleX,
      foreground: t.stop,
      background: t.stopSoft,
    ),
    'CANCELLED' => _BadgeStyle(
      label: 'Cancelled',
      icon: LucideIcons.circleX,
      foreground: t.inkSoft,
      background: t.sunken,
    ),
    'COMPLETED' => _BadgeStyle(
      label: 'Completed',
      icon: LucideIcons.circleCheck,
      foreground: t.inkSoft,
      background: t.sunken,
    ),
    'SUSPENDED' => _BadgeStyle(
      label: 'Suspended',
      icon: LucideIcons.circlePause,
      foreground: t.stop,
      background: t.stopSoft,
    ),
    'PAUSED' => _BadgeStyle(
      label: 'Paused',
      icon: LucideIcons.circlePause,
      foreground: t.inkSoft,
      background: t.sunken,
    ),
    _ => _BadgeStyle(
      label: 'Draft',
      icon: LucideIcons.filePenLine,
      foreground: t.inkSoft,
      background: t.sunken,
    ),
  };
}

class _BadgeStyle {
  const _BadgeStyle({
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final String label;
  final IconData icon;
  final Color foreground;
  final Color background;
}

/// Underline tabs with BayLine active indicator (section 6).
class SthavyaTabs extends StatelessWidget {
  const SthavyaTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final buttonStyle = Theme.of(context).textTheme.labelLarge;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(right: SthavyaSpace.s6),
            child: InkWell(
              onTap: () => onChanged(i),
              borderRadius: BorderRadius.circular(SthavyaRadius.plate),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      labels[i],
                      style: buttonStyle?.copyWith(
                        color: i == selectedIndex ? t.ink : t.inkMuted,
                        fontWeight: i == selectedIndex
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    i == selectedIndex
                        ? const BayLine(width: 24, height: 3)
                        : const SizedBox(height: 3, width: 24),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Custom bottom navigation bar with BayLine above active icon (section 6).
class SthavyaNavBar extends StatelessWidget {
  const SthavyaNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<({IconData icon, String label})> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == selectedIndex,
                    button: true,
                    label: items[i].label,
                    child: InkWell(
                      onTap: () => onSelected(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          i == selectedIndex
                              ? const BayLine(width: 24, height: 3)
                              : const SizedBox(height: 3, width: 24),
                          const SizedBox(height: 5),
                          Icon(
                            items[i].icon,
                            size: 24,
                            color: i == selectedIndex ? t.ink : t.inkMuted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: i == selectedIndex
                                      ? t.ink
                                      : t.inkMuted,
                                  fontWeight: i == selectedIndex
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 48x48 map control button with mapControl radius and float shadow (section 6).
class MapControlButton extends StatelessWidget {
  const MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SthavyaRadius.mapControl),
            boxShadow: SthavyaShadow.float,
          ),
          child: Material(
            color: t.surface,
            borderRadius: BorderRadius.circular(SthavyaRadius.mapControl),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  icon,
                  size: 22,
                  color: active ? t.route : t.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ticket date block (56x64dp, plate radius, kerb when today) (section 7.5).
class TicketDateBlock extends StatelessWidget {
  const TicketDateBlock({required this.date, this.highlight = false, super.key});

  final DateTime date;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final ist = toIst(date);
    final bg = highlight ? t.kerb : t.sunken;
    final fg = highlight ? SthavyaPalette.ink : t.ink;
    final sub = highlight ? SthavyaPalette.ink : t.inkSoft;
    return Container(
      width: 56,
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SthavyaRadius.plate),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _dayAbbr[ist.weekday - 1],
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: sub,
              fontSize: 11,
              height: 1.1,
            ),
          ),
          Text(
            '${ist.day}',
            style: sthavyaPrice(fg, size: 24).copyWith(height: 1.08),
          ),
          Text(
            _monthAbbr[ist.month - 1],
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: sub,
              fontSize: 11,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Empty-state painted bay outline (120x72, 4dp rounded kerb strokes) (section 5.3b).
class EmptyBay extends StatelessWidget {
  const EmptyBay({this.width = 120, this.height = 72, super.key});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return CustomPaint(
      size: Size(width, height),
      painter: _EmptyBayPainter(color: t.kerb),
    );
  }
}

class _EmptyBayPainter extends CustomPainter {
  const _EmptyBayPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    const inset = 2.0;
    final path = Path()
      ..moveTo(inset, inset)
      ..lineTo(inset, size.height - inset)
      ..lineTo(size.width - inset, size.height - inset)
      ..lineTo(size.width - inset, inset);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EmptyBayPainter oldDelegate) =>
      color != oldDelegate.color;
}

class SthavyaNoticeBanner extends StatelessWidget {
  const SthavyaNoticeBanner({
    required this.message,
    this.isError = false,
    this.isWarning = false,
    this.action,
    super.key,
  });

  final String message;
  final bool isError;
  final bool isWarning;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final foreground = isError
        ? t.stop
        : isWarning
            ? t.kerbInk
            : t.inkSoft;
    final background = isError
        ? t.stopSoft
        : isWarning
            ? t.kerbSoft
            : t.sunken;

    return Container(
      padding: const EdgeInsets.all(SthavyaSpace.s3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(SthavyaRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              isError ? LucideIcons.circleAlert : LucideIcons.info,
              size: 18,
              color: foreground,
            ),
          ),
          const SizedBox(width: SthavyaSpace.s2),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: SthavyaSpace.s2),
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
    final t = SthavyaTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SthavyaSpace.s6,
        vertical: SthavyaSpace.s8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const EmptyBay(),
          const SizedBox(height: SthavyaSpace.s5),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: SthavyaSpace.s2),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: t.inkSoft,
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: SthavyaSpace.s5),
            FilledButton(
              key: actionKey,
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Renders a road-sign price plate PNG for MapLibre symbol layers (section 5.1).
Future<ui.Image> renderPricePlateImage({
  required String label,
  required Color fill,
  required Color textColor,
  required Color outline,
  bool selected = false,
  double pixelRatio = 2.0,
}) async {
  final textPainter = TextPainter(
    text: TextSpan(
      text: label,
      style: TextStyle(
        fontFamily: 'BarlowSemiCondensed',
        fontFamilyFallback: const ['Hind'],
        fontSize: 15 * pixelRatio,
        fontWeight: FontWeight.w700,
        color: textColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  final hPad = 10 * pixelRatio;
  final bodyW = textPainter.width + hPad * 2;
  final bodyH = 28 * pixelRatio;
  final tailH = 6 * pixelRatio;
  final outlineW = 2 * pixelRatio;
  final totalW = bodyW + outlineW * 2;
  final totalH = bodyH + tailH + outlineW * 2;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final radius = SthavyaRadius.plate * pixelRatio;

  final rect = Rect.fromLTWH(outlineW, outlineW, bodyW, bodyH);
  final path = Path()
    ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

  final tailPath = Path()
    ..moveTo(totalW / 2 - 5 * pixelRatio, outlineW + bodyH - 1)
    ..lineTo(totalW / 2, outlineW + bodyH + tailH)
    ..lineTo(totalW / 2 + 5 * pixelRatio, outlineW + bodyH - 1)
    ..close();

  final combined = Path.combine(PathOperation.union, path, tailPath);

  if (selected) {
    canvas.drawPath(
      combined.shift(Offset(0, 2 * pixelRatio)),
      Paint()
        ..color = const Color(0x280E1C45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * pixelRatio),
    );
  }

  canvas.drawPath(
    combined,
    Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineW * 1.8
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawPath(combined, Paint()..color = fill);

  textPainter.paint(
    canvas,
    Offset(
      (totalW - textPainter.width) / 2,
      outlineW + (bodyH - textPainter.height) / 2,
    ),
  );

  final picture = recorder.endRecording();
  return picture.toImage(totalW.ceil(), totalH.ceil());
}

/// Continuous progress step header (section 7.7):
/// "Step X of Y" in caption + 4dp progress bar (no numbered circles).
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
    final t = SthavyaTokens.of(context);
    final progress = totalSteps <= 0
        ? 0.0
        : (currentStep / totalSteps).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Step $currentStep of $totalSteps',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 4,
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: t.sunken,
              valueColor: AlwaysStoppedAnimation<Color>(t.ink),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: t.inkSoft,
            ),
          ),
        ],
      ],
    );
  }
}

/// Legacy search bar kept for list view / compatibility.
class SthavyaSearchBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.sunken,
        borderRadius: BorderRadius.circular(SthavyaRadius.control),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 8),
            child: Icon(LucideIcons.search, size: 18, color: t.inkMuted),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              onTap: onTap,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: hintText,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (onFilterTap != null)
            IconButton(
              tooltip: 'Filters',
              onPressed: onFilterTap,
              icon: Badge(
                isLabelVisible: activeFilterCount > 0,
                label: Text('$activeFilterCount'),
                child: Icon(
                  LucideIcons.slidersHorizontal,
                  size: 18,
                  color: t.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
