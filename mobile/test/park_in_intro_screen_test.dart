import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/widgets/park_in_intro_screen.dart';

void main() {
  testWidgets('ParkInIntroScreen renders both logo layers, wordmark and tagline', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ParkInIntroScreen(
          isDataReady: true,
          onComplete: () => completed = true,
        ),
      ),
    );

    expect(find.byType(Image), findsNWidgets(2));
    expect(find.text('Sthavya'), findsOneWidget);
    expect(find.text('Find. Book. Park.'), findsOneWidget);
    expect(completed, isFalse);

    // Advance through the 2.5s "Park In" timeline.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 50));

    expect(completed, isTrue);
  });

  testWidgets('ParkInIntroScreen waits for data if not ready at 2.5s', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ParkInIntroScreen(
          isDataReady: false,
          onComplete: () => completed = true,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pump();
    expect(completed, isFalse);

    await tester.pumpWidget(
      MaterialApp(
        home: ParkInIntroScreen(
          isDataReady: true,
          onComplete: () => completed = true,
        ),
      ),
    );
    await tester.pump();
    expect(completed, isTrue);
  });

  testWidgets('ParkInIntroScreen respects disableAnimations accessibility setting', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ParkInIntroScreen(
            isDataReady: true,
            onComplete: () => completed = true,
          ),
        ),
      ),
    );

    await tester.pump();
    expect(completed, isTrue);
  });
}
