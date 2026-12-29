import 'package:material_ui/material_ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'STHAVYA is a demo parking marketplace foundation.',
          style: TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
