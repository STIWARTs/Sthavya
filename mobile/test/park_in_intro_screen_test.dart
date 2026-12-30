import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/widgets/park_in_intro_screen.dart';

void main() {
  testWidgets(
    'ParkInIntroScreen respects disableAnimations accessibility setting',
    (tester) async {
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
    },
  );

  testWidgets('ParkInIntroScreen fails open when video platform unavailable', (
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

    await tester.pumpAndSettle();
    expect(completed, isTrue);
  });

  testWidgets('ParkInIntroScreen waits for data before completing', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ParkInIntroScreen(
            isDataReady: false,
            onComplete: () => completed = true,
          ),
        ),
      ),
    );

    await tester.pump();
    expect(completed, isFalse);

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
