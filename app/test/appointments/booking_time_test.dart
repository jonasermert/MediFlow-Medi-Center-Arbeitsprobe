import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/appointments/booking_clock.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/appointments/screen.dart';
import 'package:mediflow/features/appointments/booking.dart';
import 'package:mediflow/features/dashboard/charts.dart';
import 'package:mediflow/features/presentation/run.dart';

void main() {
  const device = String.fromEnvironment('TEST_DEVICE_TZ');
  if (device.isNotEmpty) {
    test('the runner really uses $device in winter and summer', () {
      const expected = {
        'UTC': [0, 0],
        'Europe/Berlin': [1, 2],
        'America/Los_Angeles': [-8, -7],
        'Asia/Tokyo': [9, 9],
      };
      expect([
        for (final month in [1, 7])
          DateTime.utc(2026, month, 15, 12).toLocal().timeZoneOffset.inHours,
      ], expected[device]);
    });
  }

  for (final change in [
    (
      day: '2026-03-29',
      from: '2026-03-28T23:00Z',
      until: '2026-03-29T22:00Z',
      opening: '2026-03-29T06:00Z',
      before: '01:59',
      after: '03:00',
      hours: 23,
    ),
    (
      day: '2026-10-25',
      from: '2026-10-24T22:00Z',
      until: '2026-10-25T23:00Z',
      opening: '2026-10-25T07:00Z',
      before: '02:59',
      after: '02:00',
      hours: 25,
    ),
  ]) {
    final day = change.day;
    final start = DateTime.parse(change.from);
    final end = DateTime.parse(change.until);
    final opening = DateTime.parse(change.opening);
    const tick = Duration(milliseconds: 1);

    test('$day has ${change.hours} hours and exactly 20 distinct slots', () {
      final transition = DateTime.parse('${day}T01:00Z');
      expect(slotKey(transition.subtract(tick)), '${day}T${change.before}');
      expect(slotKey(transition), '${day}T${change.after}');
      expect(dayKey(start.subtract(tick)), isNot(day));
      expect(dayKey(start), day);
      expect(dayKey(end.subtract(tick)), day);
      expect(dayKey(end), isNot(day));
      final from = PracticeTime.midnight(opening.toLocal());
      final until = PracticeTime.midnight(opening.toLocal(), offset: 1);
      expect(from.isAtSameMomentAs(start), isTrue);
      expect(until.isAtSameMomentAs(end), isTrue);
      expect(until.difference(from).inHours, change.hours);

      final slots = appointmentSchedule.slots(opening.toLocal()).toList();
      expect(slots, hasLength(20));
      expect(slots.map(slotKey).toSet(), hasLength(20));
      for (var i = 0; i < slots.length; i++) {
        final expected = opening.add(Duration(minutes: i * 30));
        expect(slots[i].isAtSameMomentAs(expected), isTrue);
        expect(slotKey(expected.toLocal()), slotKey(slots[i]));
      }
      expect(slotKey(slots.first), '${day}T08:00');
      expect(slotKey(slots.last), '${day}T17:30');
      expect(
        slots.first
            .subtract(const Duration(minutes: 15))
            .millisecondsSinceEpoch,
        opening.millisecondsSinceEpoch - 900000,
      );
    });

    test(
      '$day SQLite range includes the first and excludes the next midnight',
      () async {
        final db = Practice(NativeDatabase.memory());
        addTearDown(db.close);
        // Query boundary probes only. The booking API rejects these off-grid times.
        // Adjacent probes overlap by 29:59.999. Assign separate resources
        // so the overlap trigger cannot silently ignore either boundary.
        final staff = await db.staffMembers();
        for (final (instant, member) in [
          (start.subtract(tick), staff.first),
          (start, staff.last),
          (end.subtract(tick), staff.first),
          (end, staff.last),
        ]) {
          await db.customStatement(
            'INSERT INTO appointments(title,start,staff_id) VALUES (?,?,?)',
            ['Grenze', instant.millisecondsSinceEpoch, member.id],
          );
        }
        expect(await db.appointments(), hasLength(4));
        expect(await db.occupiedSlots(opening.toLocal()), {
          '${day}T00:00',
          '${day}T23:59',
        });
      },
    );

    test(
      '$day local storage, wire request and cancellation agree on the slot',
      () async {
        final db = Practice(NativeDatabase.memory());
        addTearDown(db.close);
        await withClock(Clock.fixed(start), () async {
          expect(
            await db.createAppointment('Demo', opening.toLocal(), sync: true),
            isTrue,
          );
          expect(
            await db.createAppointment('Doppelt', opening, sync: true),
            isFalse,
          );
        });
        final saved = (await db.appointments()).single;
        final request = (await db.reservationRequests(Site.center)).single;
        expect(saved.start.hour, 8);
        expect(saved.start.isAtSameMomentAs(opening), isTrue);
        expect(request.slot, '${day}T08:00');
        expect(await db.occupiedSlots(start), {request.slot});
        await withClock(Clock.fixed(end), () async {
          expect(await db.cancelAppointment(saved.id), isTrue);
          final cancel = (await db.reservationRequests(Site.center)).single;
          expect(cancel.id, request.id);
          expect(cancel.slot, request.slot);
          expect(cancel.cancel, isTrue);
        });
      },
    );
  }

  test(
    'picker dates and the tour follow the Berlin calendar across New Year',
    () {
      final date = PracticeTime.fromPicker(DateTime(2026, 3, 29));
      expect(date.isAtSameMomentAs(DateTime.utc(2026, 3, 28, 23)), isTrue);
      final midnight = DateTime.utc(2026, 12, 31, 23);
      final before = TourReservations(
        midnight.subtract(const Duration(microseconds: 1)).toLocal(),
      );
      final after = TourReservations(midnight.toLocal());
      expect(slotKey(before.first), '2027-01-01T09:00');
      expect(slotKey(after.first), '2027-01-02T09:00');
    },
  );

  test('the exact start is closed and malformed slots are rejected', () {
    final start = DateTime.utc(2026, 7, 1, 6);
    const tick = Duration(microseconds: 1);
    expect(
      appointmentSchedule
          .available(start, start.subtract(tick), {})
          .first
          .isAtSameMomentAs(start),
      isTrue,
    );
    expect(appointmentSchedule.available(start, start, {}), hasLength(19));
    expect(
      appointmentSchedule.available(start, start.add(tick), {}),
      hasLength(19),
    );
    for (final invalid in [
      PracticeTime.at(2026, 7, 1, 7, 30),
      PracticeTime.at(2026, 7, 1, 8, 15),
      start.add(tick),
      PracticeTime.at(2026, 7, 1, 18),
    ]) {
      expect(appointmentSchedule.fits(invalid, 30), isFalse);
    }
    expect(
      appointmentSchedule.available(start, start, {'2026-07-01T08:30'}),
      hasLength(18),
    );
    expect(
      appointmentSchedule.available(
        start,
        PracticeTime.at(2026, 7, 1, 17, 30),
        {},
      ),
      isEmpty,
    );
  });

  test(
    'neither a stale draft nor a retry can write a past or started slot',
    () async {
      final db = Practice(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime.utc(2026, 12, 15, 10);
      await withClock(Clock.fixed(now), () async {
        final future = now.add(const Duration(minutes: 30));
        expect(
          await db.createAppointment('Bleibt', future, sync: false),
          isTrue,
        );
        final item = (await db.appointments()).single;
        for (final old in [now.subtract(const Duration(minutes: 30)), now]) {
          for (final sync in [true, false]) {
            expect(
              await db.createAppointment('Zu spät', old, sync: sync),
              isFalse,
            );
          }
          expect(await db.retryAppointment(item, old), isFalse);
        }
        expect((await db.appointments()).single, item);
        expect(await db.reservationRequests(Site.center), isEmpty);
      });
    },
  );

  test('a separate schedule can close dates and only offer complete slots', () {
    const other = BookingSchedule(
      hours: OpeningHours(9 * 60, 10 * 60 + 40),
      slotLength: Duration(minutes: 45),
      closedDates: {'2026-12-24'},
    );
    final date = PracticeTime.at(2026, 12, 24);
    expect(other.slots(date), isEmpty);
    expect(appointmentSchedule.slots(date), hasLength(20));
    expect(other.slots(PracticeTime.midnight(date, offset: 1)).map(slotKey), [
      '2026-12-25T09:00',
      '2026-12-25T09:45',
    ]);
  });

  testWidgets(
    'a selected slot disappears at its start while the dialog is open',
    (tester) async {
      final start = DateTime.utc(2026, 7, 1, 6);
      Future<void> showAt(DateTime now) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookingDialog(
                day: PracticeTime.midnight(start),
                now: now,
                occupied: const [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await showAt(start.subtract(const Duration(seconds: 1)));
      await tester.enterText(find.byType(TextField), 'Demo');
      await tester.tap(find.text('08:00'));
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Speichern');
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
      await showAt(start);
      expect(find.text('08:00'), findsNothing);
      expect(find.text('08:30'), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
    },
  );

  testWidgets(
    'the chart groups instants by practice day across the autumn change',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppointmentChart(
              today: DateTime.utc(2026, 10, 24, 22).toLocal(),
              items: [
                (
                  id: 1,
                  title: 'Demo',
                  start: DateTime.utc(2026, 10, 25, 7).toLocal(),
                  patientId: null,
                  durationMinutes: 30,
                  staffId: null,
                  seriesId: null,
                  seriesIndex: null,
                  seriesCount: null,
                  progress: AppointmentProgress.scheduled,
                  status: BookingStatus.local,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('1 Termin · 25.10. – 31.10.'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Heute.*1 Termin')), findsOneWidget);
    },
  );

  testWidgets(
    'Today follows Berlin midnight and a selected date stays pinned',
    (tester) async {
      var instant = DateTime.utc(2026, 3, 28, 22, 59, 59);
      final desk = ProviderContainer(
        overrides: [
          bookingNowProvider.overrideWith((ref) => instant.toLocal()),
        ],
      );
      addTearDown(desk.dispose);
      desk.read(sessionProvider.notifier).login(Site.center, Role.reception);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: desk,
          child: const MaterialApp(home: AppointmentsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('28.03.2026'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('Termin anlegen'),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      instant = DateTime.utc(2026, 3, 28, 23);
      desk.invalidate(bookingNowProvider);
      await tester.pumpAndSettle();
      expect(find.text('29.03.2026'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('Termin anlegen'),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byTooltip('Vorheriger Tag'));
      await tester.pumpAndSettle();
      instant = DateTime.utc(2026, 3, 29, 22);
      desk.invalidate(bookingNowProvider);
      await tester.pumpAndSettle();
      expect(find.text('28.03.2026'), findsOneWidget);
      await tester.tap(find.text('Heute'));
      await tester.pumpAndSettle();
      expect(find.text('30.03.2026'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
