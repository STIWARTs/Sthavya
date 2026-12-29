import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = SthavyaTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: SthavyaSpace.screenX,
          vertical: SthavyaSpace.s6,
        ),
        children: [
          Center(
            child: Column(
              children: [
                const SthavyaBrandMark(size: 56),
                const SizedBox(height: SthavyaSpace.s3),
                Text(
                  'STHAVYA',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 1.0.0',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: SthavyaSpace.s8),
          Text(
            'Demo build. Bays, reviews and bookings are sample data. No payments are taken.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: SthavyaSpace.s4),
          Text(
            'Service area: Raipur, Bhilai and Durg (Asia/Kolkata). No identity documents or continuous location are collected.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: t.inkSoft,
            ),
          ),
          const SizedBox(height: SthavyaSpace.s6),
          Divider(color: t.line),
          const SizedBox(height: SthavyaSpace.s5),
          Text(
            'Map and data attributions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: SthavyaSpace.s2),
          Text(
            'Base map data © OpenStreetMap contributors. Vector tiles and styles derived from OpenFreeMap (Positron, Dark, Liberty). 3D buildings use OpenStreetMap heights. Satellite imagery © Esri.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
