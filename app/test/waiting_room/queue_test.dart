import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/waiting_room/queue.dart';
import 'package:mediflow/main.dart';

void main() {
  test('profiles and queue survive reopening SQLite', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/demo.db');
    final db = Practice(NativeDatabase(file));
    await db.save(' Nova Demo ');
    final id = (await db.patients())
        .singleWhere((p) => p.name == 'Nova Demo')
        .id;
    await db.save('Neu', id: id);
    await db.setStage('A12', 'called');
    await db.close();
    final reopened = Practice(NativeDatabase(file));
    addTearDown(reopened.close);
    expect((await reopened.tickets())['A12'], 'called');
    expect(
      (await reopened.patients()).singleWhere((p) => p.id == id).name,
      'Neu',
    );
    await reopened.remove(id);
    expect(await reopened.patients(), hasLength(3));
    await expectLater(reopened.save(' '), throwsFormatException);
  });

  test('completed tickets stay closed and undo restores one step', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(sessionProvider.notifier).login(Site.center, Role.reception);
    final controller = container.read(queueProvider.notifier);
    await container.read(queueProvider.future);
    await controller.advance('A12');
    await controller.advance('A12');
    await controller.advance('A12');
    expect(container.read(queueProvider).requireValue['A12'], Stage.done);
    await controller.undo();
    await controller.undo();
    expect(container.read(queueProvider).requireValue['A12'], Stage.called);
    expect(controller.canUndo, isFalse);
  });

  testWidgets('dashboard, ticket actions, undo and profile search', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: MediFlow()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo starten'));
    await tester.pumpAndSettle();
    expect(find.text('2 wartend'), findsOneWidget);
    await tester.tap(find.text('Zur Warteliste'));
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('A12'));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Wartet · 1'), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await tester.tap(find.byTooltip('Rückgängig'));
    await tester.pumpAndSettle();
    expect(find.text('Aufgerufen · 2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.people_outline).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'mira');
    await tester.pumpAndSettle();
    expect(find.text('Mira Demo'), findsOneWidget);
    expect(find.text('Timo Muster'), findsNothing);
    tester.view.physicalSize = const Size(900, 850);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
