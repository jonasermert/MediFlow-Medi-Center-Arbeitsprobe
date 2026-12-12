import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/features/waiting_room/queue.dart';
import 'package:mediflow/main.dart';

void main() {
  test('completed tickets stay closed and undo restores one step', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(queueProvider.notifier);
    controller.advance('A12');
    controller.advance('A12');
    controller.advance('A12');
    expect(container.read(queueProvider)['A12'], Stage.done);
    controller.undo();
    controller.undo();
    expect(container.read(queueProvider)['A12'], Stage.called);
    expect(controller.canUndo, isFalse);
  });

  testWidgets('call, complete and undo A12', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MediFlow()));
    final button = find.byKey(const ValueKey('A12'));
    expect(find.text('Wartet · 2'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Wartet · 1'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    expect(find.text('Erledigt · 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Rückgängig'));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    expect(find.text('Aufgerufen · 2'), findsOneWidget);
  });
}
