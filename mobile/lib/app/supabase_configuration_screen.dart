import 'package:material_ui/material_ui.dart';

class SupabaseConfigurationScreen extends StatelessWidget {
  const SupabaseConfigurationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'STHAVYA',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF175CD3)),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('STHAVYA')),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Supabase is not configured for this build. Run the app with '
              'SUPABASE_URL and SUPABASE_ANON_KEY dart-defines.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
