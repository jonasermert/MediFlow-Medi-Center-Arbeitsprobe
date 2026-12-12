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
}
