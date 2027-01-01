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

class _VersionSeven extends Practice {
  _VersionSeven(super.executor);

  @override
  int get schemaVersion => 7;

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
          start INTEGER NOT NULL,
          patient_id INTEGER REFERENCES patients(id) ON DELETE SET NULL,
          booking_state TEXT NOT NULL DEFAULT 'local',
          request_id TEXT,
          requested_slot TEXT,
          staff_id INTEGER REFERENCES staff(id) ON DELETE SET NULL
        )
      """);
      await customStatement(
        'CREATE UNIQUE INDEX reservation_key ON appointments(request_id)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX appointment_staff_slot ON appointments(start,staff_id) WHERE staff_id IS NOT NULL',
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
    'Migration 8 erhält Termine und erzwingt Überschneidungsregeln',
    () async {
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/durations.sqlite');
      final old = _VersionSeven(NativeDatabase(file));
      await old.customStatement(
        "INSERT INTO patients(id,name) VALUES (5,'Fiktives Profil')",
      );
      await old.customStatement(
        "INSERT INTO staff(id,name) VALUES (1,'Nora Demo'),(2,'Alex Beispiel')",
      );
      await old.customStatement(
        """
      INSERT INTO appointments(
        id,title,start,patient_id,booking_state,request_id,requested_slot,staff_id
      ) VALUES (11,'Bestandstermin',?,5,'local',NULL,NULL,1)
      """,
        [_tomorrowAt(9).millisecondsSinceEpoch],
      );
      await old.close();

      final db = Practice(NativeDatabase(file));
      final existing = (await db.appointments()).single;
      expect(existing.durationMinutes, 30);
      expect(existing.patientId, 5);
      expect(existing.staffId, 1);

      final longStart = _tomorrowAt(10);
      expect(
        await db.createAppointment(
          'Langer Termin',
          longStart,
          sync: false,
          staffId: 1,
          durationMinutes: 60,
        ),
        isTrue,
      );
      expect(
        await db.createAppointment(
          'Überschneidung gleiche Person',
          _tomorrowAt(10, 30),
          sync: false,
          staffId: 1,
        ),
        isFalse,
      );
      expect(
        await db.createAppointment(
          'Paralleltermin andere Person',
          longStart,
          sync: false,
          staffId: 2,
        ),
        isTrue,
      );
      expect(
        await db.createAppointment(
          'Folgetermin andere Person',
          _tomorrowAt(10, 30),
          sync: false,
          staffId: 2,
        ),
        isTrue,
      );
      expect(
        await db.createAppointment(
          'Nicht zugeordnet',
          _tomorrowAt(10, 30),
          sync: false,
        ),
        isFalse,
      );
      await db.customStatement(
        """
      INSERT INTO appointments(title,start,booking_state,staff_id,duration_minutes)
      VALUES ('Direkter Konflikt',?,'local',1,30)
      """,
        [_tomorrowAt(10, 30).millisecondsSinceEpoch],
      );
      expect(
        await db
            .customSelect(
              "SELECT id FROM appointments WHERE title='Direkter Konflikt'",
            )
            .get(),
        isEmpty,
      );
      expect(
        await db.createAppointment(
          'Bis Feierabend',
          _tomorrowAt(17),
          sync: false,
          staffId: 1,
          durationMinutes: 60,
        ),
        isTrue,
      );
      await expectLater(
        db.createAppointment(
          'Zu spät',
          _tomorrowAt(17, 30),
          sync: false,
          staffId: 1,
          durationMinutes: 60,
        ),
        throwsFormatException,
      );
      await expectLater(
        db.createAppointment(
          'Serverdauer',
          _tomorrowAt(12),
          sync: true,
          durationMinutes: 60,
        ),
        throwsFormatException,
      );
      await db.close();

      final reopened = Practice(NativeDatabase(file));
      addTearDown(reopened.close);
      final saved = await reopened.appointments();
      expect(saved, hasLength(5));
      expect(saved.singleWhere((item) => item.id == 11).durationMinutes, 30);
      expect(
        saved
            .singleWhere((item) => item.title == 'Langer Termin')
            .durationMinutes,
        60,
      );
      expect((await reopened.reservationRequests(Site.center)), isEmpty);
    },
  );

  testWidgets(
    '60-Minuten-Buchung filtert Überschneidungen und behält die Person',
    (tester) async {
      final day = _tomorrowAt(0);
      final occupiedStart = _tomorrowAt(9, 30);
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
                      day: day,
                      occupied: [
                        (
                          id: 1,
                          title: 'Fiktiver Bestandstermin',
                          start: occupiedStart,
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
      expect(find.text('09:00'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('booking-duration')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('60 Minuten').last);
      await tester.pumpAndSettle();
      expect(find.text('09:00'), findsNothing);
      expect(find.text('17:00'), findsOneWidget);
      expect(find.text('17:30'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('booking-staff')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alex Beispiel').last);
      await tester.pumpAndSettle();
      expect(find.text('09:00'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Fiktiver Langtermin');
      await tester.pumpAndSettle();
      await tester.tap(find.text('09:00'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Speichern'));
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();

      expect(saved?.durationMinutes, 60);
      expect(saved?.staffId, 2);
    },
  );
}
