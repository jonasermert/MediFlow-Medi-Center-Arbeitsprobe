import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('reception can call and undo a ticket on device', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MediFlow()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Demo starten'));
    await tester.tap(find.text('Demo starten'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zur Warteliste'));
    await tester.tap(find.text('Zur Warteliste'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('A12')));
    await tester.pumpAndSettle();
    expect(find.text('Wartet · 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Rückgängig'));
    await tester.pumpAndSettle();
    expect(find.text('Wartet · 2'), findsOneWidget);
  });

  testWidgets('a booking conflict and reset leave the login untouched', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MediFlow()));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Präsentation starten'));
    await tap(find.text('Weiter'));
    await tap(find.text('09:00 vormerken'));
    expect(find.text('Zeit bereits belegt'), findsOneWidget);
    await tap(find.text('09:30 anfragen'));
    expect(find.text('Bestätigt'), findsOneWidget);
    await tap(find.byTooltip('Rundgang zurücksetzen'));
    await tap(find.text('Zurücksetzen'));
    await tap(find.text('Weiter'));
    expect(find.text('Noch keine Vormerkung'), findsOneWidget);
    await tap(find.byTooltip('Präsentation schließen'));
    expect(find.text('Demo starten'), findsOneWidget);
  });
}
