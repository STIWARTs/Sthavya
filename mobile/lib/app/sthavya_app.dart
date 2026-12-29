import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/home_screen.dart';

class SthavyaApp extends StatelessWidget {
  const SthavyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'STHAVYA',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF175CD3)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
