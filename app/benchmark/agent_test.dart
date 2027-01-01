import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/features/team/tasks.dart';

void main() {
  late ProviderContainer container;
  setUp(() {
    container = ProviderContainer();
    container.read(sessionProvider.notifier).login(Site.center, Role.reception);
  });
  tearDown(() => container.dispose());

  testWidgets('assign_ui', (tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TasksScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Aufgabe zuweisen').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nora Demo'));
    await tester.pumpAndSettle();
    expect(find.text('Nora Demo'), findsOneWidget);
    final tasks = await container.read(tasksProvider.future);
    final team = await container.read(staffProvider.future);
    expect(
      tasks.first.staffId,
      team.singleWhere((s) => s.name == 'Nora Demo').id,
    );
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 offen'), findsOneWidget);
  });

  test('owner_lifecycle', () async {
    final service = container.read(workspaceProvider);
    await service.addStaff('Demo 171');
    final id = (await container.read(
      staffProvider.future,
    )).singleWhere((s) => s.name == 'Demo 171').id;
    final task = (await container.read(tasksProvider.future)).first;
    await service.assign(task.id, id);
    await service.renameStaff(id, 'Demo 172');
    expect(
      (await container.read(
        staffProvider.future,
      )).singleWhere((s) => s.id == id).name,
      'Demo 172',
    );
    expect((await container.read(tasksProvider.future)).first.staffId, id);
    await service.removeStaff(id);
    final updated = (await container.read(
      tasksProvider.future,
    )).singleWhere((t) => t.id == task.id);
    expect(updated.staffId, isNull);
    expect(updated.title, task.title);
    expect(
      (await container.read(staffProvider.future)).any((s) => s.id == id),
      isFalse,
    );
  });

  test('site_isolation', () async {
    final task = (await container.read(tasksProvider.future)).first;
    final owner = (await container.read(staffProvider.future)).first;
    await container.read(workspaceProvider).assign(task.id, owner.id);
    final session = container.read(sessionProvider.notifier);
    session.login(Site.north, Role.reception);
    expect(
      (await container.read(
        tasksProvider.future,
      )).every((t) => t.staffId == null),
      isTrue,
    );
    session.login(Site.center, Role.reception);
    expect(
      (await container.read(tasksProvider.future)).first.staffId,
      owner.id,
    );
  });

  testWidgets('read_only_guest', (tester) async {
    container.read(sessionProvider.notifier).login(Site.center, Role.guest);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TasksScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tagesplan prüfen'), findsOneWidget);
    expect(find.byTooltip('Aufgabe zuweisen'), findsNothing);
    final service = container.read(workspaceProvider);
    await expectLater(service.assign(1, 1), throwsStateError);
    await expectLater(service.removeStaff(1), throwsStateError);
    await expectLater(service.addStaff('Demo'), throwsStateError);
    await expectLater(service.renameStaff(1, 'Demo'), throwsStateError);
  });
}
