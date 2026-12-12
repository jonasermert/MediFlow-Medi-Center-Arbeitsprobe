import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'practice.dart';
import 'session.dart';
export 'session.dart';

typedef Appointment = ({int id, String title, DateTime start, int? patientId});
typedef PracticeTask = ({int id, String title, bool done, int? staffId});
typedef StaffMember = ({int id, String name});

final staffProvider = FutureProvider<List<StaffMember>>((ref) async {
  final rows = await ref
      .watch(databaseProvider)
      .customSelect('SELECT * FROM staff ORDER BY name COLLATE NOCASE, id')
      .get();
  return [
    for (final row in rows)
      (id: row.read<int>('id'), name: row.read<String>('name')),
  ];
});

final appointmentsProvider = FutureProvider<List<Appointment>>((ref) async {
  final rows = await ref
      .watch(databaseProvider)
      .customSelect('SELECT * FROM appointments ORDER BY start')
      .get();
  return [
    for (final row in rows)
      (
        id: row.read<int>('id'),
        title: row.read<String>('title'),
        patientId: row.readNullable<int>("patient_id"),
        start: DateTime.fromMillisecondsSinceEpoch(row.read<int>('start')),
      ),
  ];
});

final tasksProvider = FutureProvider<List<PracticeTask>>((ref) async {
  final rows = await ref
      .watch(databaseProvider)
      .customSelect('SELECT * FROM tasks ORDER BY done, id DESC')
      .get();
  return [
    for (final row in rows)
      (
        id: row.read<int>('id'),
        title: row.read<String>('title'),
        staffId: row.readNullable<int>("staff_id"),
        done: row.read<int>('done') != 0,
      ),
  ];
});

final workspaceProvider = Provider(Workspace.new);

class Workspace {
  Workspace(this.ref);
  Future<void> addStaff(String name) async {
    await _db.customStatement('INSERT INTO staff(name) VALUES (?)', [
      _title(name),
    ]);
    ref.invalidate(staffProvider);
  }

  Future<void> renameStaff(int id, String name) async {
    await _db.customStatement('UPDATE staff SET name=? WHERE id=?', [
      _title(name),
      id,
    ]);
    ref.invalidate(staffProvider);
  }

  Future<void> removeStaff(int id) async {
    await _db.customStatement('DELETE FROM staff WHERE id=?', [id]);
    ref.invalidate(staffProvider);
    ref.invalidate(tasksProvider);
  }

  Future<void> assign(int taskId, int? staffId) async {
    await _db.customStatement('UPDATE tasks SET staff_id=? WHERE id=?', [
      staffId,
      taskId,
    ]);
    ref.invalidate(tasksProvider);
  }

  final Ref ref;

  Practice get _db {
    if (!ref.read(sessionProvider).canEdit) throw StateError('Nur Lesezugriff');
    return ref.read(databaseProvider);
  }

  String _title(String value) {
    if (value.trim().isEmpty) throw const FormatException();
    return value.trim();
  }

  Future<bool> book(String title, DateTime start, {int? patientId}) async {
    if (start.hour < 8 ||
        start.hour >= 18 ||
        start.minute % 30 != 0 ||
        start.second != 0 ||
        start.millisecond != 0 ||
        start.microsecond != 0) {
      throw const FormatException();
    }
    final db = _db;
    final created = await db.transaction(() async {
      await db.customStatement(
        'INSERT INTO appointments(title,start,patient_id) VALUES (?,?,?) ON CONFLICT(start) DO NOTHING',
        [_title(title), start.millisecondsSinceEpoch, patientId],
      );
      return (await db.customSelect('SELECT changes() AS n').getSingle())
              .read<int>('n') ==
          1;
    });
    ref.invalidate(appointmentsProvider);
    return created;
  }

  Future<void> cancel(int id) async {
    await _db.customStatement('DELETE FROM appointments WHERE id=?', [id]);
    ref.invalidate(appointmentsProvider);
  }

  Future<void> addTask(String title) async {
    await _db.customStatement('INSERT INTO tasks(title) VALUES (?)', [
      _title(title),
    ]);
    ref.invalidate(tasksProvider);
  }

  Future<void> toggle(int id, bool done) async {
    await _db.customStatement('UPDATE tasks SET done=? WHERE id=?', [
      done ? 1 : 0,
      id,
    ]);
    ref.invalidate(tasksProvider);
  }

  Future<void> deleteTask(int id) async {
    await _db.customStatement('DELETE FROM tasks WHERE id=?', [id]);
    ref.invalidate(tasksProvider);
  }
}
