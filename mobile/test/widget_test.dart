import 'package:flutter_test/flutter_test.dart';
import 'package:sthavya_mobile/app/sthavya_app.dart';

void main() {
  testWidgets('home opens About and back returns to home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SthavyaApp());

    expect(find.text('STHAVYA'), findsNWidgets(2));
    expect(find.text('About'), findsOneWidget);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('About'), findsOneWidget);
    expect(
      find.text('STHAVYA is a demo parking marketplace foundation.'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('STHAVYA'), findsNWidgets(2));
    expect(find.text('About'), findsOneWidget);
  });
}
