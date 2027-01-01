import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/appointments/booking.dart';

class _VersionSix extends Practice {
  _VersionSix(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE patients(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        'CREATE TABLE staff(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement("""
        CREATE TABLE appointments(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          start INTEGER NOT NULL UNIQUE,
          patient_id INTEGER REFERENCES patients(id) ON DELETE SET NULL,
          booking_state TEXT NOT NULL DEFAULT 'local',
          request_id TEXT,
          requested_slot TEXT
        )
      """);
      await customStatement(
        'CREATE UNIQUE INDEX reservation_key ON appointments(request_id)',
      );
      await customStatement(
        'CREATE TABLE sync_receipts(channel TEXT PRIMARY KEY, last_success INTEGER NOT NULL)',
      );
    },
  );
}

DateTime _tomorrowAt(int hour, [int minute = 0]) {
  final today = PracticeTime.now();
  return PracticeTime.at(today.year, today.month, today.day + 1, hour, minute);
}

void main() {
  test(
    'migration 7 preserves old bookings and allows separate staff slots',
    () async {
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/staff.sqlite');
      final start = _tomorrowAt(8);
      final old = _VersionSix(NativeDatabase(file));
      await old.customStatement(
        "INSERT INTO patients(id,name) VALUES (5,'Fiktives Profil')",
      );
      await old.customStatement(
        "INSERT INTO staff(id,name) VALUES (1,'Nora Demo'),(2,'Alex Beispiel')",
      );
      await old.customStatement(
        """
      INSERT INTO appointments(
        id,title,start,patient_id,booking_state,request_id,requested_slot
      ) VALUES (11,'Alttermin',?,5,'pending','request-alt','2027-01-15T08:00')
      """,
        [start.millisecondsSinceEpoch],
      );
      await old.close();

      final migrated = Practice(NativeDatabase(file));
      final previous = (await migrated.appointments()).single;
      expect(previous, (
        id: 11,
        title: 'Alttermin',
        start: start,
        patientId: 5,
        staffId: null,
        durationMinutes: 30,
        status: BookingStatus.pending,
        progress: AppointmentProgress.scheduled,
        seriesId: null,
        seriesIndex: null,
        seriesCount: null,
      ));
      expect(
        (await migrated.reservationRequests(Site.center)).single.id,
        'request-alt',
      );
      expect(
        await migrated.createAppointment(
          'Konflikt mit Alttermin',
          start,
          sync: false,
          staffId: 1,
        ),
        isFalse,
      );

      final sharedTime = _tomorrowAt(8, 30);
      expect(
        await migrated.createAppointment(
          'Termin Nora',
          sharedTime,
          sync: false,
          staffId: 1,
        ),
        isTrue,
      );
      expect(
        await migrated.createAppointment(
          'Termin Alex',
          sharedTime,
          sync: false,
          staffId: 2,
        ),
        isTrue,
      );
      expect(
        await migrated.createAppointment(
          'Doppelbuchung Nora',
          sharedTime,
          sync: false,
          staffId: 1,
        ),
        isFalse,
      );
      expect(
        await migrated.createAppointment(
          'Nicht zugeordnet',
          sharedTime,
          sync: false,
        ),
        isFalse,
      );
      await migrated.close();

      final reopened = Practice(NativeDatabase(file));
      addTearDown(reopened.close);
      final saved = await reopened.appointments();
      expect(saved, hasLength(3));
      expect(saved.where((item) => item.staffId == 1), hasLength(1));
      expect(saved.where((item) => item.staffId == 2), hasLength(1));
      expect(saved.singleWhere((item) => item.id == 11).staffId, isNull);
      await reopened.customStatement('DELETE FROM staff WHERE id=?', [1]);
      expect(
        (await reopened.appointments())
            .singleWhere((item) => item.title == 'Termin Nora')
            .staffId,
        isNull,
      );
      expect(
        (await reopened.reservationRequests(Site.center)).single.id,
        'request-alt',
      );
    },
  );

  testWidgets('local booking selects a staff member and its free time', (
    tester,
  ) async {
    final tomorrow = _tomorrowAt(8);
    BookingDraft? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                saved = await showDialog<BookingDraft>(
                  context: context,
                  builder: (_) => BookingDialog(
                    day: tomorrow,
                    occupied: [
                      (
                        id: 1,
                        title: 'Fiktiver Termin',
                        start: tomorrow,
                        patientId: null,
                        staffId: 1,
                        durationMinutes: 30,
                        status: BookingStatus.local,
                        progress: AppointmentProgress.scheduled,
                        seriesId: null,
                        seriesIndex: null,
                        seriesCount: null,
                      ),
                    ],
                    localStaffMode: true,
                    localStaff: [
                      (id: 1, name: 'Nora Demo'),
                      (id: 2, name: 'Alex Beispiel'),
                    ],
                  ),
                );
              },
              child: const Text('Termin anlegen'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Termin anlegen'));
    await tester.pumpAndSettle();
    expect(find.text('08:00'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('booking-staff')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alex Beispiel').last);
    await tester.pumpAndSettle();
    expect(find.text('08:00'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Neuer Demo-Termin');
    await tester.pumpAndSettle();
    await tester.tap(find.text('08:00'));
    await tester.pumpAndSettle();
    final save = find.text('Speichern');
    await tester.ensureVisible(save);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Speichern'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(saved?.staffId, 2);
    expect(saved?.start, tomorrow);
  });
}
