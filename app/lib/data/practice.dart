import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'auth/session.dart';

typedef Patient = ({int id, String name});

class Practice extends GeneratedDatabase {
  Practice(super.executor);
  Future<void> _addHandovers() => customStatement("""
    CREATE TABLE handovers(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      created INTEGER NOT NULL,
      author TEXT NOT NULL,
      note TEXT NOT NULL CHECK(length(note)<=500),
      snapshot TEXT NOT NULL,
      confirmed_by TEXT,
      confirmed_at INTEGER,
      CHECK((confirmed_by IS NULL)=(confirmed_at IS NULL))
    )
  """);

  Future<void> _addVisits() async {
    await customStatement("""
      CREATE TABLE visits(
        id TEXT PRIMARY KEY NOT NULL DEFAULT (lower(hex(randomblob(16)))),
        patient_id INTEGER REFERENCES patients(id) ON DELETE SET NULL,
        appointment_id INTEGER REFERENCES appointments(id) ON DELETE SET NULL,
        arrived INTEGER NOT NULL,
        area TEXT NOT NULL CHECK(area IN ('main','side')),
        stage TEXT NOT NULL DEFAULT 'waiting'
          CHECK(stage IN ('waiting','called','treating','done','voided','absent')),
        priority INTEGER NOT NULL DEFAULT 0 CHECK(priority IN (0,1)),
        calls INTEGER NOT NULL DEFAULT 0,
        version INTEGER NOT NULL DEFAULT 0,
        revision INTEGER NOT NULL DEFAULT 0,
        dirty INTEGER NOT NULL DEFAULT 1
      )
    """);
    await customStatement("""
      CREATE UNIQUE INDEX active_patient ON visits(patient_id)
      WHERE stage IN ('waiting','called','treating')
    """);
    await customStatement("""
      CREATE UNIQUE INDEX checked_appointment ON visits(appointment_id)
      WHERE stage NOT IN ('voided','absent')
    """);
  }

  Future<void> _addTeam() async {
    await customStatement(
      'CREATE TABLE staff(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
    );
    await customStatement(
      'ALTER TABLE tasks ADD COLUMN staff_id INTEGER REFERENCES staff(id) ON DELETE SET NULL',
    );
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN patient_id INTEGER REFERENCES patients(id) ON DELETE SET NULL',
    );
    await customStatement(
      "INSERT INTO staff(name) VALUES ('Nora Demo'), ('Alex Beispiel')",
    );
  }

  Future<void> _addAppointmentProgress() async {
    await customStatement(
      "ALTER TABLE appointments ADD COLUMN progress_state TEXT NOT NULL DEFAULT 'scheduled' CHECK(progress_state IN ('scheduled','arrived','in_progress','completed'))",
    );
    // Keep status events when appointment rows are replaced or removed.
    await customStatement("""
      CREATE TABLE appointment_status_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        appointment_id INTEGER NOT NULL,
        previous_state TEXT NOT NULL
          CHECK(previous_state IN ('scheduled','arrived','in_progress','completed')),
        new_state TEXT NOT NULL
          CHECK(new_state IN ('scheduled','arrived','in_progress','completed')),
        actor TEXT NOT NULL,
        changed_at INTEGER NOT NULL
      )
    """);
    await customStatement(
      'CREATE INDEX appointment_status_history_order ON appointment_status_history(appointment_id,changed_at,id)',
    );
  }

  Future<void> _addOperations() async {
    await customStatement(
      'CREATE TABLE appointments(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, start INTEGER NOT NULL UNIQUE)',
    );
    await customStatement(
      'CREATE TABLE tasks(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0)',
    );
    await customStatement(
      "INSERT INTO tasks(title) VALUES ('Empfang vorbereiten'), ('Tagesplan prüfen')",
    );
  }

  Future<void> _addTicketSync() async {
    await customStatement(
      'ALTER TABLE tickets ADD COLUMN version INTEGER NOT NULL DEFAULT 0',
    );
    await customStatement(
      'ALTER TABLE tickets ADD COLUMN pending INTEGER NOT NULL DEFAULT 0',
    );
    await customStatement('ALTER TABLE tickets ADD COLUMN conflict_stage TEXT');
    await customStatement(
      'ALTER TABLE tickets ADD COLUMN conflict_version INTEGER',
    );
    // Keep progress made before the first sync instead of replacing it on pull.
    await customStatement("""
      UPDATE tickets SET pending=1
      WHERE stage <> CASE code WHEN 'B04' THEN 'called' ELSE 'waiting' END
    """);
  }

  Future<void> _addReservations() async {
    await customStatement(
      "ALTER TABLE appointments ADD COLUMN booking_state TEXT NOT NULL DEFAULT 'local'",
    );
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN request_id TEXT',
    );
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN requested_slot TEXT',
    );
    await customStatement(
      'CREATE UNIQUE INDEX reservation_key ON appointments(request_id)',
    );
  }

  Future<void> _addSyncReceipts() => customStatement(
    'CREATE TABLE sync_receipts(channel TEXT PRIMARY KEY, last_success INTEGER NOT NULL)',
  );

  Future<void> _addStaffAssignments() async {
    await customStatement("""
      CREATE TABLE appointments_v7(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        start INTEGER NOT NULL,
        patient_id INTEGER REFERENCES patients(id) ON DELETE SET NULL,
        booking_state TEXT NOT NULL DEFAULT 'local',
        request_id TEXT,
        requested_slot TEXT,
        staff_id INTEGER REFERENCES staff(id) ON DELETE SET NULL
      )
    """);
    await customStatement("""
      INSERT INTO appointments_v7(
        id,title,start,patient_id,booking_state,request_id,requested_slot
      )
      SELECT id,title,start,patient_id,booking_state,request_id,requested_slot
      FROM appointments
    """);
    await customStatement('DROP TABLE appointments');
    await customStatement('ALTER TABLE appointments_v7 RENAME TO appointments');
    await customStatement(
      'CREATE UNIQUE INDEX reservation_key ON appointments(request_id)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX appointment_staff_slot ON appointments(start,staff_id) WHERE staff_id IS NOT NULL',
    );
  }

  Future<void> _addAppointmentDurations() async {
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN duration_minutes INTEGER NOT NULL DEFAULT 30 CHECK(duration_minutes IN (30,60))',
    );
    await customStatement("""
      CREATE TRIGGER appointment_no_resource_overlap_insert
      BEFORE INSERT ON appointments
      WHEN EXISTS (
        SELECT 1 FROM appointments existing
        WHERE NEW.start < existing.start + existing.duration_minutes * 60000
          AND existing.start < NEW.start + NEW.duration_minutes * 60000
          AND (
            NEW.staff_id IS NULL OR existing.staff_id IS NULL
            OR NEW.staff_id = existing.staff_id
          )
      )
      BEGIN
        SELECT RAISE(IGNORE);
      END
    """);
    // Keep cascade unassignment possible when another person has a parallel booking.
    await customStatement("""
      CREATE TRIGGER appointment_no_resource_overlap_update
      BEFORE UPDATE OF start, duration_minutes, staff_id ON appointments
      WHEN NOT (OLD.staff_id IS NOT NULL AND NEW.staff_id IS NULL)
        AND EXISTS (
        SELECT 1 FROM appointments existing
        WHERE existing.id <> NEW.id
          AND NEW.start < existing.start + existing.duration_minutes * 60000
          AND existing.start < NEW.start + NEW.duration_minutes * 60000
          AND (
            NEW.staff_id IS NULL OR existing.staff_id IS NULL
            OR NEW.staff_id = existing.staff_id
          )
      )
      BEGIN
        SELECT RAISE(IGNORE);
      END
    """);
  }

  Future<void> _addAppointmentSeries() async {
    await customStatement('ALTER TABLE appointments ADD COLUMN series_id TEXT');
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN series_index INTEGER',
    );
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN series_count INTEGER',
    );
    await customStatement(
      'CREATE UNIQUE INDEX appointment_series_position ON appointments(series_id,series_index) WHERE series_id IS NOT NULL',
    );
  }

  Future<void> _addAppointmentWaitlist() async {
    await customStatement("""
      CREATE TABLE appointment_waitlist(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        first_date INTEGER NOT NULL,
        last_date INTEGER NOT NULL,
        earliest_minute INTEGER NOT NULL,
        latest_minute INTEGER NOT NULL,
        duration_minutes INTEGER NOT NULL CHECK(duration_minutes IN (30,60)),
        staff_id INTEGER REFERENCES staff(id) ON DELETE SET NULL,
        created_at INTEGER NOT NULL,
        state TEXT NOT NULL DEFAULT 'waiting'
          CHECK(state IN ('waiting','offered','accepted','declined','expired','cancelled'))
      )
    """);
    await customStatement(
      'CREATE INDEX appointment_waitlist_order ON appointment_waitlist(state,created_at,id)',
    );
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN waitlist_entry_id INTEGER REFERENCES appointment_waitlist(id) ON DELETE SET NULL',
    );
    await customStatement(
      'ALTER TABLE appointments ADD COLUMN offer_expires_at INTEGER',
    );
    await customStatement(
      'CREATE UNIQUE INDEX appointment_waitlist_offer ON appointments(waitlist_entry_id) WHERE waitlist_entry_id IS NOT NULL',
    );
  }

  static Future<Practice> open(Site site) async {
    final folder = await getApplicationSupportDirectory();
    return Practice(
      NativeDatabase.createInBackground(
        File(
          '${folder.path}/mediflow${serverDemo ? '' : '_demo'}${site == Site.center ? '' : '_north'}.sqlite',
        ),
      ),
    );
  }

  @override
  int get schemaVersion => 13;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement("PRAGMA foreign_keys = ON");
    },
    onUpgrade: (_, from, to) => transaction(() async {
      if (from < 2) await _addOperations();
      if (from < 3) await _addTeam();
      if (from < 4) await _addTicketSync();
      if (from < 5) await _addReservations();
      if (from < 6) await _addSyncReceipts();
      if (from < 7) await _addStaffAssignments();
      if (from < 8) await _addAppointmentDurations();
      if (from < 9) await _addAppointmentSeries();
      if (from < 10) await _addAppointmentWaitlist();
      if (from < 11) await _addAppointmentProgress();
      if (from < 12) await _addVisits();
      if (from < 13) await _addHandovers();
    }),
    onCreate: (_) async {
      await _addOperations();
      await customStatement(
        'CREATE TABLE patients(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        "INSERT INTO patients(name) VALUES ('Mira Demo'), ('Timo Muster'), ('Lena Beispiel')",
      );
      await customStatement(
        'CREATE TABLE tickets(code TEXT PRIMARY KEY, stage TEXT NOT NULL)',
      );
      await customStatement(
        "INSERT INTO tickets VALUES ('A12','waiting'), ('A13','waiting'), ('B04','called')",
      );
      await _addTeam();
      await _addTicketSync();
      await _addReservations();
      await _addSyncReceipts();
      await _addStaffAssignments();
      await _addAppointmentDurations();
      await _addAppointmentSeries();
      await _addAppointmentWaitlist();
      await _addAppointmentProgress();
      await _addVisits();
      await _addHandovers();
    },
  );

  Future<List<Patient>> patients() async => [
    for (final row in await customSelect(
      'SELECT id, name FROM patients ORDER BY name COLLATE NOCASE, id',
    ).get())
      (id: row.read<int>('id'), name: row.read<String>('name')),
  ];

  Future<void> save(String name, {int? id}) async {
    final value = name.trim();
    if (value.isEmpty || value.length > 80) throw const FormatException();
    if (id == null) {
      await customStatement('INSERT INTO patients(name) VALUES (?)', [value]);
    } else {
      await customStatement('UPDATE patients SET name=? WHERE id=?', [
        value,
        id,
      ]);
    }
  }

  Future<void> remove(int id) =>
      customStatement('DELETE FROM patients WHERE id=?', [id]);

  Future<Map<String, String>> tickets() async => {
    for (final row in await customSelect(
      'SELECT * FROM tickets ORDER BY code',
    ).get())
      row.read<String>('code'): row.read<String>('stage'),
  };

  Future<DateTime?> lastSuccessfulSync(String channel) async {
    final rows = await customSelect(
      'SELECT last_success FROM sync_receipts WHERE channel=?',
      variables: [Variable.withString(channel)],
    ).get();
    if (rows.isEmpty) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      rows.single.read<int>('last_success'),
    );
  }

  Future<void> recordSuccessfulSync(String channel, DateTime time) =>
      customStatement(
        """
        INSERT INTO sync_receipts(channel,last_success) VALUES (?,?)
        ON CONFLICT(channel) DO UPDATE SET last_success=excluded.last_success
        """,
        [channel, time.millisecondsSinceEpoch],
      );

  Future<List<({int id, String name})>> staffMembers() async => [
    for (final row in await customSelect(
      'SELECT id,name FROM staff ORDER BY name COLLATE NOCASE,id',
    ).get())
      (id: row.read<int>('id'), name: row.read<String>('name')),
  ];

  Future<bool> setStage(
    String code,
    String stage, {
    String? expected,
    bool protectConflict = false,
  }) async {
    final changed = await customUpdate(
      'UPDATE tickets SET stage=?, pending=1 WHERE code=?'
      '${expected == null ? '' : ' AND stage=?'}'
      '${protectConflict ? ' AND conflict_stage IS NULL' : ''}',
      variables: [
        Variable.withString(stage),
        Variable.withString(code),
        if (expected != null) Variable.withString(expected),
      ],
    );
    return changed == 1;
  }
}

final databasesProvider = Provider<Map<Site, Practice>>((ref) {
  final databases = {
    for (final site in Site.values) site: Practice(NativeDatabase.memory()),
  };
  for (final db in databases.values) {
    ref.onDispose(db.close);
  }
  return databases;
});

final databaseProvider = Provider<Practice>((ref) {
  final session = ref.watch(sessionProvider);
  if (ref.watch(serverModeProvider) && !session.canEdit) {
    throw StateError('Kein Zugriff auf die Praxisdaten');
  }
  return ref.watch(databasesProvider)[session.site]!;
});

final patientsProvider = FutureProvider(
  (ref) => ref.watch(databaseProvider).patients(),
);
