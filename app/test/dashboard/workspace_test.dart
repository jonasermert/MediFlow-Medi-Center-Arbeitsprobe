import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';

class LegacyDatabase extends Practice {
  LegacyDatabase(super.executor);
  @override
  int get schemaVersion => 1;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE patients(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        'CREATE TABLE tickets(code TEXT PRIMARY KEY, stage TEXT NOT NULL)',
      );
    },
  );
}

void main() {
  test('upgrade keeps existing aliases and allows persistent tasks', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/v1.sqlite');
    final old = LegacyDatabase(NativeDatabase(file));
    await old.save('Test Demo');
    await old.close();
    final db = Practice(NativeDatabase(file));
    expect((await db.patients()).single.name, 'Test Demo');
    await db.customStatement("INSERT INTO tasks(title) VALUES ('Test')");
    await db.close();
    final check = Practice(NativeDatabase(file));
    addTearDown(check.close);
    expect(await check.customSelect('SELECT * FROM tasks').get(), hasLength(3));
  });

  test(
    'concurrent bookings, site isolation, task changes and guest access',
    () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final session = c.read(sessionProvider.notifier);
      session.login(Site.center, Role.reception);
      final service = c.read(workspaceProvider);
      final tomorrow = PracticeTime.midnight(PracticeTime.now(), offset: 1);
      final slot = appointmentSchedule.slots(tomorrow).first;
      final booked = await Future.wait([
        service.book('A', slot),
        service.book('B', slot),
      ]);
      expect(booked.where((v) => v), hasLength(1));
      await service.addTask('Neue Aufgabe');
      final id = (await c.read(tasksProvider.future)).first.id;
      await service.toggle(id, true);
      expect(
        (await c.read(
          tasksProvider.future,
        )).singleWhere((t) => t.id == id).done,
        isTrue,
      );
      session.login(Site.north, Role.reception);
      expect(await c.read(tasksProvider.future), hasLength(2));
      expect(await service.book('Nord', slot), isTrue);
      session.login(Site.center, Role.guest);
      await expectLater(service.deleteTask(id), throwsStateError);
      await expectLater(service.cancel(1), throwsStateError);
      session.login(Site.center, Role.reception);
      await service.deleteTask(id);
      await service.cancel(
        (await c.read(appointmentsProvider.future)).single.id,
      );
      expect(await c.read(appointmentsProvider.future), isEmpty);
    },
  );
}
