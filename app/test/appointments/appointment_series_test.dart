import 'dart:io';

import 'package:clock/clock.dart';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/features/appointments/booking.dart';

class _VersionEight extends Practice {
  _VersionEight(super.executor);

  @override
  int get schemaVersion => 8;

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
          staff_id INTEGER REFERENCES staff(id) ON DELETE SET NULL,
          duration_minutes INTEGER NOT NULL DEFAULT 30 CHECK(duration_minutes IN (30,60))
        )
      """);
      await customStatement(
        'CREATE UNIQUE INDEX reservation_key ON appointments(request_id)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX appointment_staff_slot ON appointments(start,staff_id) WHERE staff_id IS NOT NULL',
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
    },
  );
}

DateTime _tomorrowAt(int hour, [int minute = 0]) {
  final today = PracticeTime.now();
  return PracticeTime.at(today.year, today.month, today.day + 1, hour, minute);
}

Future<Practice> _openMemoryPractice() async {
  final practice = Practice(NativeDatabase.memory());
  await practice.customSelect('SELECT 1').get();
  return practice;
}

void main() {
  test(
    'Migration 9 erhält Termine und ist nach erneutem Öffnen stabil',
    () async {
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/series.sqlite');
      final start = _tomorrowAt(9);
      final old = _VersionEight(NativeDatabase(file));
      await old.customStatement(
        "INSERT INTO patients(id,name) VALUES (5,'Fiktives Profil')",
      );
      await old.customStatement(
        "INSERT INTO staff(id,name) VALUES (2,'Alex Beispiel')",
      );
      await old.customStatement(
        """
      INSERT INTO appointments(
        id,title,start,patient_id,booking_state,staff_id,duration_minutes
      ) VALUES (11,'Bestandstermin',?,5,'local',2,60)
      """,
        [start.millisecondsSinceEpoch],
      );
      await old.close();

      final migrated = Practice(NativeDatabase(file));
      final existing = (await migrated.appointments()).single;
      expect(existing.id, 11);
      expect(existing.title, 'Bestandstermin');
      expect(existing.patientId, 5);
      expect(existing.staffId, 2);
      expect(existing.durationMinutes, 60);
      expect(existing.seriesId, isNull);
      await migrated.close();

      final reopened = Practice(NativeDatabase(file));
      addTearDown(reopened.close);
      expect((await reopened.appointments()).single, existing);
      expect(
        await reopened.createAppointmentSeries(
          'Fiktive Serie',
          _tomorrowAt(11),
          count: 2,
          staffId: 2,
        ),
        isTrue,
      );
    },
  );

  test('Serie umfasst 2 bis 12 Wochen und Konflikte bleiben atomar', () async {
    final practice = await _openMemoryPractice();
    addTearDown(practice.close);
    final first = _tomorrowAt(9);
    final conflict = PracticeTime.at(
      first.year,
      first.month,
      first.day + 14,
      9,
    );
    expect(
      await practice.createAppointment(
        'Fiktiver Konflikt',
        conflict,
        sync: false,
        staffId: 1,
      ),
      isTrue,
    );
    expect(
      await practice.createAppointmentSeries(
        'Nicht vollständig speichern',
        first,
        count: 4,
        staffId: 1,
      ),
      isFalse,
    );
    expect((await practice.appointments()).map((item) => item.title), [
      'Fiktiver Konflikt',
    ]);

    expect(
      await practice.createAppointmentSeries(
        'Wöchentliche Demoserie',
        first,
        count: 12,
        staffId: 2,
      ),
      isTrue,
    );
    final series = (await practice.appointments())
        .where((item) => item.seriesId != null)
        .toList();
    expect(series, hasLength(12));
    expect(
      series.map((item) => item.seriesIndex),
      List.generate(12, (i) => i + 1),
    );
    expect(series.every((item) => item.seriesCount == 12), isTrue);
    expect(series.map((item) => item.start.hour), everyElement(9));
    expect(
      series.map((item) => item.start.weekday),
      everyElement(first.weekday),
    );
    for (var index = 1; index < series.length; index++) {
      expect(
        DateTime.utc(
          series[index].start.year,
          series[index].start.month,
          series[index].start.day,
        ).difference(
          DateTime.utc(
            series[index - 1].start.year,
            series[index - 1].start.month,
            series[index - 1].start.day,
          ),
        ),
        const Duration(days: 7),
      );
    }
  });

  test(
    'Änderungen ab einer Wiederholung erhalten den Wochenrhythmus',
    () async {
      final practice = await _openMemoryPractice();
      addTearDown(practice.close);
      final first = _tomorrowAt(9);
      expect(
        await practice.createAppointmentSeries(
          'Ursprünglicher Titel',
          first,
          count: 4,
          patientId: 1,
          staffId: 1,
        ),
        isTrue,
      );
      final before = (await practice.appointments())
          .where((item) => item.seriesId != null)
          .toList();
      final selected = before[1];
      final changedStart = PracticeTime.at(
        selected.start.year,
        selected.start.month,
        selected.start.day,
        10,
      );

      expect(
        await practice.updateLocalAppointment(
          selected,
          title: 'Geänderter Titel',
          start: changedStart,
          patientId: 1,
          staffId: 1,
          durationMinutes: 60,
          scope: AppointmentSeriesScope.fromOccurrence,
        ),
        isTrue,
      );
      final after = (await practice.appointments())
          .where((item) => item.seriesId == selected.seriesId)
          .toList();
      expect(after, hasLength(4));
      expect(after.first.start, first);
      expect(after.first.title, 'Ursprünglicher Titel');
      expect(after.first.durationMinutes, 30);
      for (final item in after.skip(1)) {
        expect(item.title, 'Geänderter Titel');
        expect(item.start.hour, 10);
        expect(item.durationMinutes, 60);
      }
      expect(after.map((item) => item.seriesIndex), [1, 2, 3, 4]);

      final allFutureAnchor = after[2];
      final shiftedAnchor = PracticeTime.at(
        allFutureAnchor.start.year,
        allFutureAnchor.start.month,
        allFutureAnchor.start.day + 7,
        11,
      );
      expect(
        await practice.updateLocalAppointment(
          allFutureAnchor,
          title: 'Zukunftstitel',
          start: shiftedAnchor,
          patientId: 1,
          staffId: 1,
          durationMinutes: 30,
          scope: AppointmentSeriesScope.allFuture,
        ),
        isTrue,
      );
      final shifted = (await practice.appointments())
          .where((item) => item.seriesId == selected.seriesId)
          .toList();
      expect(shifted.map((item) => item.start.hour), everyElement(11));
      expect(shifted.map((item) => item.title), everyElement('Zukunftstitel'));
      expect(shifted.map((item) => item.start), [
        for (var week = 1; week <= 4; week++)
          PracticeTime.at(first.year, first.month, first.day + week * 7, 11),
      ]);

      final collision = PracticeTime.at(
        shifted[1].start.year,
        shifted[1].start.month,
        shifted[1].start.day,
        12,
      );
      expect(
        await practice.createAppointment(
          'Fiktiver Zielkonflikt',
          collision,
          sync: false,
          staffId: 1,
        ),
        isTrue,
      );
      final failedChange = await practice.updateLocalAppointment(
        shifted[2],
        title: 'Darf nicht teilweise gespeichert werden',
        start: PracticeTime.at(
          shifted[2].start.year,
          shifted[2].start.month,
          shifted[2].start.day,
          12,
        ),
        patientId: 1,
        staffId: 1,
        durationMinutes: 30,
        scope: AppointmentSeriesScope.allFuture,
      );
      expect(failedChange, isFalse);
      final unchanged = (await practice.appointments())
          .where((item) => item.seriesId == selected.seriesId)
          .toList();
      expect(
        unchanged.map((item) => item.start),
        shifted.map((item) => item.start),
      );
      expect(
        unchanged.map((item) => item.title),
        everyElement('Zukunftstitel'),
      );
    },
  );

  test(
    'Absage eines einzelnen Serientermins lässt Ausnahmen bestehen',
    () async {
      final practice = await _openMemoryPractice();
      addTearDown(practice.close);
      expect(
        await practice.createAppointmentSeries(
          'Fiktive Serie',
          _tomorrowAt(9),
          count: 4,
          staffId: 1,
        ),
        isTrue,
      );
      final series = (await practice.appointments())
          .where((item) => item.seriesId != null)
          .toList();
      expect(
        await practice.cancelAppointmentSeries(
          series[1],
          AppointmentSeriesScope.single,
        ),
        isTrue,
      );
      final remaining = (await practice.appointments())
          .where((item) => item.seriesId == series.first.seriesId)
          .toList();
      expect(remaining.map((item) => item.seriesIndex), [1, 3, 4]);
      expect(remaining.every((item) => item.seriesCount == 4), isTrue);
    },
  );

  test(
    'Absage ab einer Wiederholung lässt frühere Termine unangetastet',
    () async {
      final practice = await _openMemoryPractice();
      addTearDown(practice.close);
      expect(
        await practice.createAppointmentSeries(
          'Fiktive Serie',
          _tomorrowAt(9),
          count: 4,
          staffId: 1,
        ),
        isTrue,
      );
      final series = (await practice.appointments())
          .where((item) => item.seriesId != null)
          .toList();
      expect(
        await practice.cancelAppointmentSeries(
          series[1],
          AppointmentSeriesScope.fromOccurrence,
        ),
        isTrue,
      );
      final remaining = (await practice.appointments())
          .where((item) => item.seriesId == series.first.seriesId)
          .toList();
      expect(remaining.map((item) => item.seriesIndex), [1]);
    },
  );

  test(
    'Absage aller zukünftigen Wiederholungen erhält die Vergangenheit',
    () async {
      final practice = await _openMemoryPractice();
      addTearDown(practice.close);
      final today = PracticeTime.midnight(PracticeTime.now());
      final first = PracticeTime.at(today.year, today.month, today.day - 21, 9);
      expect(
        await withClock(
          Clock.fixed(first.subtract(const Duration(days: 1))),
          () => practice.createAppointmentSeries(
            'Fiktive Serie',
            first,
            count: 5,
            staffId: 1,
          ),
        ),
        isTrue,
      );
      final series = (await practice.appointments())
          .where((item) => item.seriesId != null)
          .toList();
      expect(
        await practice.cancelAppointmentSeries(
          series[2],
          AppointmentSeriesScope.allFuture,
        ),
        isTrue,
      );
      final remaining = (await practice.appointments())
          .where((item) => item.seriesId == series.first.seriesId)
          .toList();
      expect(
        remaining.every((item) => !item.start.isAfter(DateTime.now())),
        isTrue,
      );
      expect(remaining.map((item) => item.seriesIndex), containsAll([1, 2, 3]));
    },
  );

  test(
    'Wöchentliche Termine bewahren die lokale Uhrzeit an DST-Wochen',
    () async {
      final practice = await _openMemoryPractice();
      addTearDown(practice.close);
      for (final start in [
        PracticeTime.at(2027, 3, 21, 9),
        PracticeTime.at(2027, 10, 24, 9),
      ]) {
        expect(
          await withClock(
            Clock.fixed(DateTime.utc(2027)),
            () => practice.createAppointmentSeries(
              'DST-Demo',
              start,
              count: 2,
              staffId: start.month == 3 ? 1 : 2,
            ),
          ),
          isTrue,
        );
      }
      final items = (await practice.appointments())
          .where((item) => item.seriesId != null)
          .toList();
      expect(items, hasLength(4));
      expect(items.map((item) => item.start.hour), everyElement(9));
      expect(items.map((item) => item.start.minute), everyElement(0));
      expect(
        items
            .where((item) => item.start.month == 3)
            .map((item) => item.start.day),
        [21, 28],
      );
      expect(
        items
            .where((item) => item.start.month == 10)
            .map((item) => item.start.day),
        [24, 31],
      );
    },
  );

  testWidgets('Buchungsdialog legt eine wöchentliche Serie an', (tester) async {
    final start = _tomorrowAt(0);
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
                    day: start,
                    occupied: const [],
                    localStaffMode: true,
                    localStaff: const [(id: 1, name: 'Nora Demo')],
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
    await tester.tap(find.text('Wöchentlich wiederholen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('booking-series-count')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 Termine').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Fiktive Serie');
    await tester.tap(find.text('09:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Serie anlegen'));
    await tester.pumpAndSettle();
    expect(saved?.seriesCount, 5);
    expect(saved?.start.hour, 9);
  });
}
