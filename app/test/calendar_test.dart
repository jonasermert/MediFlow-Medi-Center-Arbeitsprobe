import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/features/appointments.dart';

void main() {
  testWidgets('a booking requires a title and an unoccupied half-hour', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingDialog(
            day: DateTime(2027, 1, 5),
            occupied: [(id: 1, title: 'Demo', start: DateTime(2027, 1, 5, 8))],
          ),
        ),
      ),
    );
    final save = find.widgetWithText(FilledButton, 'Speichern');
    expect(find.text('08:00'), findsNothing);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.tap(find.text('08:30'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Demo');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  });
}
