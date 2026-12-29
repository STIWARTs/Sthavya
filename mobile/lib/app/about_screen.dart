import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        children: [
          SthavyaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SthavyaBrandMark(size: 44),
                    const SizedBox(width: SthavyaSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'STHAVYA',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          const SthavyaDemoBadge(label: 'DEMO build'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SthavyaSpacing.lg),
                Text(
                  'STHAVYA is a demo parking marketplace foundation.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: SthavyaSpacing.sm),
                Text(
                  'Built with synthetic Raipur listings and schedule-based availability. No real payments are collected.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ).sthavyaFadeSlide(context),
          const SizedBox(height: SthavyaSpacing.md),
          SthavyaCard(
            child: Column(
              children: [
                _InfoRow(
                  icon: LucideIcons.mapPin,
                  title: 'Pilot city',
                  value: 'Raipur · Asia/Kolkata',
                ),
                const Divider(height: SthavyaSpacing.xxl),
                _InfoRow(
                  icon: LucideIcons.shieldCheck,
                  title: 'Privacy',
                  value: 'No identity documents or continuous location',
                ),
              ],
            ),
          ).sthavyaFadeSlide(context, delay: const Duration(milliseconds: 50)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: SthavyaColors.primarySoft,
            borderRadius: BorderRadius.circular(SthavyaRadius.sm),
          ),
          child: Icon(icon, size: 18, color: SthavyaColors.primary),
        ),
        const SizedBox(width: SthavyaSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(value, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
