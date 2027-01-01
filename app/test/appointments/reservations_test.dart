import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy, Variable;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_api.dart';
import 'package:mediflow/data/appointments/reservation_reply.dart'
    show decodeReservationReply;
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/data/appointments/reservation_sync.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/appointments/screen.dart';

class _V4 extends Practice {
  _V4(super.executor);
  @override
  int get schemaVersion => 4;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE patients(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        "INSERT INTO patients(id,name) VALUES (7,'Fiktives Profil')",
      );
      await customStatement(
        'CREATE TABLE staff(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        'CREATE TABLE appointments(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, start INTEGER NOT NULL UNIQUE, patient_id INTEGER)',
      );
    },
  );
}

class _Api implements ReservationApi {
  bool offline = false;
  final sent = <ReservationRequest>[];
  ReservationReply reply = ReservationReply.confirmed;
  Completer<void>? submitStarted;
  Completer<void>? submitHold;

  @override
  Future<Map<String, Set<String>>> occupied(DateTime day) async {
    if (offline) throw const SocketException('offline');
    return {
      'center': {'${dayKey(day)}T08:00'},
      'north': <String>{},
    };
  }

  @override
  Future<ReservationReply> submit(ReservationRequest request) async {
    sent.add(request);
    final started = submitStarted;
    if (started != null && !started.isCompleted) {
      started.complete();
    }
    await submitHold?.future;
    if (offline) throw const SocketException('offline');
    return request.cancel ? ReservationReply.cancelled : reply;
  }
}

class _LostReply extends _Api {
  final accepted = <String>{};

  @override
  Future<ReservationReply> submit(ReservationRequest request) async {
    sent.add(request);
    accepted.add(request.id);
    if (sent.length == 1) throw TimeoutException('Reply lost');
    return ReservationReply.confirmed;
  }
}

class _SwappedReply extends _Api {
  @override
  Future<ReservationReply> submit(ReservationRequest request) async {
    sent.add(request);
    final replacement = request.id.startsWith('0') ? '1' : '0';
    return decodeReservationReply(request, 200, {
      'id': sent.length == 1
          ? '$replacement${request.id.substring(1)}'
          : request.id,
      'site': request.site,
      'slot': request.slot,
      'state': 'confirmed',
    });
  }
}

class _V9 extends Practice {
  _V9(super.executor);

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE patients(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        "INSERT INTO patients(id,name) VALUES (1,'Fiktives Profil')",
      );
      await customStatement(
        'CREATE TABLE staff(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
      );
      await customStatement(
        "INSERT INTO staff(id,name) VALUES (1,'Nora Demo')",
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
          duration_minutes INTEGER NOT NULL DEFAULT 30,
          series_id TEXT,
          series_index INTEGER,
          series_count INTEGER
        )
      """);
    },
  );
}

ProviderContainer _desk(_Api api) {
  final c = ProviderContainer(
    overrides: [reservationApiProvider.overrideWithValue(api)],
  );
  addTearDown(c.dispose);
  c.read(sessionProvider.notifier).login(Site.center, Role.reception);
  return c;
}

DateTime _tomorrow() {
  final today = PracticeTime.now();
  return PracticeTime.at(today.year, today.month, today.day + 1, 8);
}

DateTime _futureSlot(int days) {
  final today = PracticeTime.now();
  return PracticeTime.at(today.year, today.month, today.day + days, 8);
}

Future<String> _waitlistState(Practice db, int id) async =>
    (await db
            .customSelect(
              'SELECT state FROM appointment_waitlist WHERE id=?',
              variables: [Variable.withInt(id)],
            )
            .getSingle())
        .read<String>('state');

Future<void> _calendar(WidgetTester tester, ProviderContainer c) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(home: AppointmentsScreen()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Nächster Tag'));
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox.shrink());
  c.read(sessionProvider.notifier).logout();
  c.read(reservationSyncProvider);
  await tester.pumpAndSettle();
}

void main() {
  test('QA B-04 wrong ID keeps the original pending until retry', () async {
    final api = _SwappedReply();
    final c = _desk(api);
    final db = c.read(databaseProvider);
    await db.createAppointment('Demo', _tomorrow(), sync: true);
    final worker = c.read(reservationSyncProvider.notifier);
    await worker.run();
    final first = api.sent.single;
    expect((await db.appointments()).single.status, BookingStatus.pending);
    expect(await db.reservationRequests(Site.center), [first]);
    expect(c.read(reservationSyncProvider).retrySeconds, 2);

    await worker.run();
    expect(api.sent, [first, first]);
    expect((await db.appointments()).single.status, BookingStatus.confirmed);
    expect(c.read(reservationSyncProvider).retrySeconds, isNull);
    expect(await db.reservationRequests(Site.center), isEmpty);
  });

  test('QA B-02 timeout retries the same accepted request', () async {
    final api = _LostReply();
    final c = _desk(api);
    final db = c.read(databaseProvider);
    await db.createAppointment('Demo', _tomorrow(), sync: true);
    final worker = c.read(reservationSyncProvider.notifier);
    await worker.run();
    final first = api.sent.single;
    expect(api.accepted, {first.id});
    expect((await db.appointments()).single.status, BookingStatus.pending);
    expect(c.read(reservationSyncProvider).retrySeconds, 2);

    await worker.run();
    expect(api.sent, [first, first]);
    expect(api.accepted, hasLength(1));
    expect((await db.appointments()).single.status, BookingStatus.confirmed);
    expect(c.read(reservationSyncProvider).retrySeconds, isNull);
    expect(await db.reservationRequests(Site.center), isEmpty);
  });

  test('QA B-02 lost response keeps the request after reopen', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/replay.sqlite');
    final db = Practice(NativeDatabase(file));
    final slot = _tomorrow();
    await db.createAppointment('Demo', slot, sync: true);
    final original = (await db.reservationRequests(Site.center)).single;
    final row = (await db.appointments()).single;
    expect(row.status, BookingStatus.pending);
    // The server accepted the request. No reply reached the local store.
    await db.close();

    final opened = Practice(NativeDatabase(file));
    addTearDown(opened.close);
    final replay = (await opened.reservationRequests(Site.center)).single;
    expect(replay, original);
    expect(replay.cancel, isFalse);
    expect(replay.slot, slotKey(slot));
    expect((await opened.appointments()).single.status, BookingStatus.pending);
    await opened.applyReservation(replay, ReservationReply.confirmed);
    await opened.applyReservation(original, ReservationReply.confirmed);
    final saved = (await opened.appointments()).single;
    expect(saved.id, row.id);
    expect(saved.status, BookingStatus.confirmed);
    expect(await opened.reservationRequests(Site.center), isEmpty);
  });

  test('QA B-03 only B can confirm the replacement slot', () async {
    final db = Practice(NativeDatabase.memory());
    addTearDown(db.close);
    final start = _tomorrow();
    final next = start.add(const Duration(minutes: 30));
    await db.createAppointment('Demo', start, sync: true, patientId: 1);
    final a = (await db.reservationRequests(Site.center)).single;
    await db.applyReservation(a, ReservationReply.conflict);
    final row = (await db.appointments()).single;
    expect(row.status, BookingStatus.conflict);
    expect(await db.retryAppointment(row, next), isTrue);
    final b = (await db.reservationRequests(Site.center)).single;
    expect(b.id, isNot(a.id));
    expect(b.slot, slotKey(next));

    await db.applyReservation(a, ReservationReply.confirmed);
    expect((await db.appointments()).single.status, BookingStatus.pending);
    expect((await db.reservationRequests(Site.center)).single, b);
    await db.applyReservation(b, ReservationReply.confirmed);
    await db.applyReservation(a, ReservationReply.conflict);
    final saved = (await db.appointments()).single;
    expect(saved.id, row.id);
    expect(saved.title, 'Demo');
    expect(saved.patientId, 1);
    expect(saved.start.isAtSameMomentAs(next), isTrue);
    expect(saved.status, BookingStatus.confirmed);
    expect(await db.reservationRequests(Site.center), isEmpty);
  });

  test(
    'v4 appointments stay local, pending requests survive reopening',
    () async {
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/reservations.sqlite');
      final start = _tomorrow();
      final old = _V4(NativeDatabase(file));
      await old.customStatement(
        "INSERT INTO appointments(title,start,patient_id) VALUES ('Demo',?,7)",
        [start.millisecondsSinceEpoch],
      );
      await old.close();
      final db = Practice(NativeDatabase(file));
      final item = (await db.appointments()).single;
      expect(item.status, BookingStatus.local);
      expect(item.start.isAtSameMomentAs(start), isTrue);
      expect(item.patientId, 7);
      expect(await db.reservationRequests(Site.center), isEmpty);
      expect(await db.retryAppointment(item, start), isTrue);
      final request = (await db.reservationRequests(Site.center)).single;
      expect(request.id, matches(r'^[0-9a-f]{32}$'));
      await db.close();
      final opened = Practice(NativeDatabase(file));
      addTearDown(opened.close);
      expect((await opened.reservationRequests(Site.center)).single, request);
      expect(request.slot, slotKey(start));
      final reloaded = (await opened.appointments()).single;
      expect(reloaded.start.isAtSameMomentAs(start), isTrue);
      expect(reloaded.patientId, 7);
      expect(await opened.cancelAppointment(item.id), isTrue);
      await opened.applyReservation(request, ReservationReply.confirmed);
      expect(
        (await opened.appointments()).single.status,
        BookingStatus.cancelling,
      );
      final cancel = (await opened.reservationRequests(Site.center)).single;
      expect(cancel.cancel, isTrue);
      expect(cancel.id, request.id);
      await opened.applyReservation(cancel, ReservationReply.cancelled);
      expect(await opened.appointments(), isEmpty);
    },
  );

  test(
    'schema 11 preserves bookings, waitlist and status history after reopening',
    () async {
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/waitlist.sqlite');
      final start = _futureSlot(2);
      final old = _V9(NativeDatabase(file));
      await old.customStatement(
        "INSERT INTO appointments(title,start,patient_id,staff_id) VALUES ('Fiktiver Termin',?,1,1)",
        [start.millisecondsSinceEpoch],
      );
      await old.close();

      final upgraded = Practice(NativeDatabase(file));
      final original = (await upgraded.appointments()).single;
      expect(original.status, BookingStatus.local);
      expect(original.patientId, 1);
      expect(original.staffId, 1);
      final entryId = await upgraded.addAppointmentWaitlistEntry(
        patientId: 1,
        title: 'Kontrolltermin',
        firstDate: start,
        lastDate: start,
        earliestMinute: 8 * 60,
        latestMinute: 8 * 60 + 30,
        durationMinutes: 30,
        staffId: null,
      );
      final entry = (await upgraded.activeWaitlistEntries()).single;
      expect(entry.id, entryId);
      expect(entry.state, AppointmentWaitlistState.waiting);
      expect(entry.title, 'Kontrolltermin');

      final changedAt = DateTime(2026, 12, 12, 9);
      expect(
        await upgraded.updateAppointmentProgress(
          original.id,
          AppointmentProgress.arrived,
          actor: 'Empfang',
          changedAt: changedAt,
        ),
        isTrue,
      );
      await upgraded.close();

      final restored = Practice(NativeDatabase(file));
      addTearDown(restored.close);
      final appointment = (await restored.appointments()).single;
      expect(appointment.id, original.id);
      expect(appointment.start, original.start);
      expect(appointment.progress, AppointmentProgress.arrived);
      final restoredEntry = (await restored.activeWaitlistEntries()).single;
      expect(restoredEntry.id, entryId);
      expect(restoredEntry.state, AppointmentWaitlistState.waiting);
      final history = await restored.appointmentStatusHistory(original.id);
      expect(history, hasLength(1));
      expect(history.single.previous, AppointmentProgress.scheduled);
      expect(history.single.next, AppointmentProgress.arrived);
      expect(history.single.actor, 'Empfang');
      expect(history.single.changedAt, changedAt);
    },
  );

  test('appointment progress corrections append attributed history', () async {
    final db = Practice(NativeDatabase.memory());
    addTearDown(db.close);
    final slot = _futureSlot(2);
    expect(
      await db.createAppointment('Fiktiver Termin', slot, sync: false),
      isTrue,
    );
    final item = (await db.appointments()).single;
    expect(item.progress, AppointmentProgress.scheduled);

    for (final progress in [
      AppointmentProgress.arrived,
      AppointmentProgress.inProgress,
      AppointmentProgress.completed,
      AppointmentProgress.arrived,
    ]) {
      expect(
        await db.updateAppointmentProgress(item.id, progress, actor: 'Empfang'),
        isTrue,
      );
    }
    expect(
      await db.updateAppointmentProgress(
        item.id,
        AppointmentProgress.arrived,
        actor: 'Empfang',
      ),
      isFalse,
    );
    await expectLater(
      db.updateAppointmentProgress(
        item.id,
        AppointmentProgress.completed,
        actor: '  ',
      ),
      throwsA(isA<FormatException>()),
    );

    final history = await db.appointmentStatusHistory(item.id);
    expect(
      history
          .map((change) => (change.previous, change.next, change.actor))
          .toList(),
      [
        (AppointmentProgress.completed, AppointmentProgress.arrived, 'Empfang'),
        (
          AppointmentProgress.inProgress,
          AppointmentProgress.completed,
          'Empfang',
        ),
        (
          AppointmentProgress.arrived,
          AppointmentProgress.inProgress,
          'Empfang',
        ),
        (AppointmentProgress.scheduled, AppointmentProgress.arrived, 'Empfang'),
      ],
    );
    expect(
      (await db.appointments()).single.progress,
      AppointmentProgress.arrived,
    );
  });

  test('cancellation offers the slot FIFO to matching waiters only', () async {
    final db = Practice(NativeDatabase.memory());
    addTearDown(db.close);
    final slot = _tomorrow();
    final date = PracticeTime.at(slot.year, slot.month, slot.day);
    final now = DateTime.now();
    Future<int> add({
      required int patientId,
      required DateTime firstDate,
      DateTime? lastDate,
      int earliest = 8 * 60,
      int latest = 8 * 60 + 30,
      int duration = 30,
      int? staffId,
      required int order,
    }) => db.addAppointmentWaitlistEntry(
      patientId: patientId,
      title: 'Wartetermin $order',
      firstDate: firstDate,
      lastDate: lastDate ?? firstDate,
      earliestMinute: earliest,
      latestMinute: latest,
      durationMinutes: duration,
      staffId: staffId,
      createdAt: DateTime(2026, 1, 1).add(Duration(seconds: order)),
    );

    final wrongDate = await add(
      patientId: 1,
      firstDate: PracticeTime.midnight(date, offset: 1),
      order: 1,
    );
    final wrongTime = await add(
      patientId: 1,
      firstDate: date,
      earliest: 9 * 60,
      latest: 9 * 60 + 30,
      order: 2,
    );
    final wrongDuration = await add(
      patientId: 1,
      firstDate: date,
      duration: 60,
      order: 3,
    );
    final wrongStaff = await add(
      patientId: 2,
      firstDate: date,
      staffId: 2,
      order: 4,
    );
    final first = await add(
      patientId: 1,
      firstDate: date,
      staffId: 1,
      order: 5,
    );
    final second = await add(patientId: 2, firstDate: date, order: 6);

    expect(
      await db.createAppointment(
        'Abgesagter Termin',
        slot,
        sync: false,
        patientId: 1,
        staffId: 1,
      ),
      isTrue,
    );
    final appointment = (await db.appointments()).single;
    expect(await db.cancelAppointment(appointment.id, now), isFalse);

    var entries = await db.activeWaitlistEntries();
    expect(
      entries.singleWhere((entry) => entry.id == first).state,
      AppointmentWaitlistState.offered,
    );
    expect(
      entries.singleWhere((entry) => entry.id == second).state,
      AppointmentWaitlistState.waiting,
    );
    for (final id in [wrongDate, wrongTime, wrongDuration, wrongStaff]) {
      expect(
        entries.singleWhere((entry) => entry.id == id).state,
        AppointmentWaitlistState.waiting,
      );
    }
    expect((await db.appointments()).single.status, BookingStatus.offered);
    expect(await db.declineAppointmentWaitlistOffer(first), isTrue);

    entries = await db.activeWaitlistEntries();
    expect(await _waitlistState(db, first), 'declined');
    expect(
      entries.singleWhere((entry) => entry.id == second).state,
      AppointmentWaitlistState.offered,
    );
    expect(await db.confirmAppointmentWaitlistOffer(second), isTrue);
    final booked = (await db.appointments()).single;
    expect(booked.status, BookingStatus.local);
    expect(booked.patientId, 2);
    expect(booked.staffId, 1);
    expect(booked.start, slot);
    expect(
      (await db.activeWaitlistEntries()).where(
        (entry) => entry.state == AppointmentWaitlistState.offered,
      ),
      isEmpty,
    );
  });

  test(
    'offers expire after 24 hours and advance before the slot begins',
    () async {
      final db = Practice(NativeDatabase.memory());
      addTearDown(db.close);
      final slot = _futureSlot(3);
      final date = PracticeTime.at(slot.year, slot.month, slot.day);
      final now = DateTime.now();
      Future<int> add(int patientId, int order) =>
          db.addAppointmentWaitlistEntry(
            patientId: patientId,
            title: 'Wartetermin $order',
            firstDate: date,
            lastDate: date,
            earliestMinute: 8 * 60,
            latestMinute: 8 * 60 + 30,
            durationMinutes: 30,
            staffId: null,
            createdAt: now.add(Duration(seconds: order)),
          );

      final first = await add(1, 1);
      final second = await add(2, 2);
      await db.createAppointment('Abgesagter Termin', slot, sync: false);
      final appointment = (await db.appointments()).single;
      await db.cancelAppointment(appointment.id, now);
      final offered = (await db.activeWaitlistEntries()).singleWhere(
        (entry) => entry.id == first,
      );
      expect(
        offered.offerExpiresAt!.millisecondsSinceEpoch,
        now.add(const Duration(hours: 24)).millisecondsSinceEpoch,
      );

      final deadline = now.add(const Duration(hours: 24));
      final before = deadline.subtract(const Duration(milliseconds: 1));
      expect(await db.refreshAppointmentWaitlist(before), isFalse);
      expect(await _waitlistState(db, first), 'offered');
      expect(await db.refreshAppointmentWaitlist(deadline), isTrue);
      final entries = await db.activeWaitlistEntries();
      expect(await _waitlistState(db, first), 'expired');
      expect(
        entries.singleWhere((entry) => entry.id == second).state,
        AppointmentWaitlistState.offered,
      );
      expect(entries.single.offeredStart, slot);
    },
  );

  test('series cancellation offers each released occurrence once', () async {
    final db = Practice(NativeDatabase.memory());
    addTearDown(db.close);
    final firstSlot = _tomorrow();
    final lastSlot = PracticeTime.at(
      firstSlot.year,
      firstSlot.month,
      firstSlot.day + 7,
      firstSlot.hour,
    );
    final firstDate = PracticeTime.at(
      firstSlot.year,
      firstSlot.month,
      firstSlot.day,
    );
    final lastDate = PracticeTime.at(
      lastSlot.year,
      lastSlot.month,
      lastSlot.day,
    );
    Future<int> add(int patientId, int order) => db.addAppointmentWaitlistEntry(
      patientId: patientId,
      title: 'Wartetermin $order',
      firstDate: firstDate,
      lastDate: lastDate,
      earliestMinute: 8 * 60,
      latestMinute: 8 * 60,
      durationMinutes: 30,
      staffId: null,
      createdAt: DateTime(2026, 1, 1).add(Duration(seconds: order)),
    );
    final first = await add(1, 1);
    final second = await add(2, 2);
    expect(
      await db.createAppointmentSeries(
        'Wöchentliche Serie',
        firstSlot,
        count: 2,
      ),
      isTrue,
    );
    final series = await db.appointments();
    expect(
      await db.cancelAppointmentSeries(
        series.first,
        AppointmentSeriesScope.allFuture,
      ),
      isTrue,
    );
    final offers = await db.activeWaitlistEntries();
    expect(offers.map((entry) => entry.id), [first, second]);
    expect(offers.map((entry) => entry.offeredStart), [firstSlot, lastSlot]);
    expect(
      (await db.appointments()).map((item) => item.status),
      everyElement(BookingStatus.offered),
    );
  });

  test('server-backed reservations reject the local waitlist', () async {
    final api = _Api();
    final c = _desk(api);
    final db = c.read(databaseProvider);
    final slot = _tomorrow();
    final date = PracticeTime.at(slot.year, slot.month, slot.day);
    await expectLater(
      c
          .read(workspaceProvider)
          .addAppointmentWaitlistEntry(
            patientId: 1,
            title: 'Kontrolltermin',
            firstDate: date,
            lastDate: date,
            earliestMinute: 8 * 60,
            latestMinute: 8 * 60,
            durationMinutes: 30,
            staffId: null,
          ),
      throwsA(isA<FormatException>()),
    );
    expect(await db.activeWaitlistEntries(), isEmpty);
    expect(api.sent, isEmpty);
  });

  testWidgets('the local calendar lets reception accept a waitlist offer', (
    tester,
  ) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).login(Site.center, Role.reception);
    final db = c.read(databaseProvider);
    final slot = _tomorrow();
    await _calendar(tester, c);
    await tester.tap(find.byTooltip('Termin-Warteliste'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vormerken'));
    await tester.tap(find.text('Vormerken'));
    await tester.pumpAndSettle();
    final request = (await db.activeWaitlistEntries()).single;
    expect(request.patientId, (await db.patients()).first.id);
    expect(request.state, AppointmentWaitlistState.waiting);
    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();

    await c
        .read(workspaceProvider)
        .book('Abgesagter Termin', slot, patientId: 2);
    final original = (await db.appointments()).single;
    await c.read(workspaceProvider).cancel(original.id);

    await tester.pumpAndSettle();
    expect(find.text('Neues Terminangebot'), findsOneWidget);
    await tester.tap(find.byTooltip('Termin-Warteliste'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Annehmen'));
    await tester.tap(find.text('Annehmen'));
    await tester.pumpAndSettle();

    final appointment = (await db.appointments()).single;
    expect(appointment.title, 'Kontrolltermin');
    expect(appointment.patientId, request.patientId);
    expect(appointment.status, BookingStatus.local);
    expect(await db.activeWaitlistEntries(), isEmpty);
    await _close(tester, c);
  });

  testWidgets('the local calendar tracks appointment progress and history', (
    tester,
  ) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).login(Site.center, Role.reception);
    final db = c.read(databaseProvider);
    await _calendar(tester, c);
    await c
        .read(workspaceProvider)
        .book('Fiktiver Kontrolltermin', _tomorrow(), patientId: 1);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ablaufstatus ändern'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Angekommen'));
    await tester.pumpAndSettle();
    expect(
      (await db.appointments()).single.progress,
      AppointmentProgress.arrived,
    );

    await tester.tap(find.byTooltip('Statusverlauf anzeigen'));
    await tester.pumpAndSettle();
    expect(find.text('Geplant → Angekommen'), findsOneWidget);
    expect(find.textContaining('Empfang'), findsOneWidget);
    await tester.tap(find.text('Schließen'));
    await _close(tester, c);
  });

  test('server-backed appointments reject local progress changes', () async {
    final api = _Api();
    final c = _desk(api);
    final db = c.read(databaseProvider);
    await db.createAppointment('Fiktiver Termin', _tomorrow(), sync: true);
    final item = (await db.appointments()).single;

    await expectLater(
      c
          .read(workspaceProvider)
          .updateAppointmentProgress(item.id, AppointmentProgress.arrived),
      throwsA(isA<FormatException>()),
    );
    expect(
      (await db.appointments()).single.progress,
      AppointmentProgress.scheduled,
    );
    expect(await db.appointmentStatusHistory(item.id), isEmpty);
    expect(api.sent, isEmpty);
  });

  test(
    'a guest cannot upload, rebook or cancel another desk’s request',
    () async {
      final api = _Api();
      final c = _desk(api);
      final db = c.read(databaseProvider);
      await db.createAppointment('Demo', _tomorrow(), sync: true);
      final item = (await db.appointments()).single;
      c.read(sessionProvider.notifier).login(Site.center, Role.guest);
      await c.read(reservationSyncProvider.notifier).run();
      final desk = c.read(workspaceProvider);
      await expectLater(desk.retryBooking(item, item.start), throwsStateError);
      await expectLater(desk.cancel(item.id), throwsStateError);
      await expectLater(desk.book('Demo', item.start), throwsStateError);
      expect(api.sent, isEmpty);
      expect((await db.appointments()).single, item);
    },
  );

  test(
    'an offline cancellation is delivered even after changing sites',
    () async {
      final api = _Api();
      final c = _desk(api);
      final db = c.read(databaseProvider);
      final service = c.read(workspaceProvider);
      await service.book('Demo', _tomorrow());
      final worker = c.read(reservationSyncProvider.notifier);
      await worker.run();
      final item = (await db.appointments()).single;
      expect(item.status, BookingStatus.confirmed);
      api.offline = true;
      expect(await service.cancel(item.id), isTrue);
      await worker.run();
      expect((await db.appointments()).single.status, BookingStatus.cancelling);
      expect(c.read(reservationSyncProvider).retrySeconds, 2);
      c.read(sessionProvider.notifier).login(Site.north, Role.reception);
      api.offline = false;
      await c.read(reservationSyncProvider.notifier).run();
      expect(await db.lastSuccessfulSync('reservations'), isNotNull);
      expect(api.sent.last.cancel, isTrue);
      expect(api.sent.last.id, api.sent.first.id);
      expect(api.sent.last.site, 'center');
      expect(await db.appointments(), isEmpty);
    },
  );

  test(
    'eine Absage während der Reservierung übersteht eine verspätete Zusage',
    () async {
      final api = _Api()
        ..submitStarted = Completer<void>()
        ..submitHold = Completer<void>();
      final c = _desk(api);
      final db = c.read(databaseProvider);
      final start = _tomorrow();
      await db.createAppointment('Demo', start, sync: true);
      final worker = c.read(reservationSyncProvider.notifier);
      final uploading = worker.run();
      await api.submitStarted!.future;

      final item = (await db.appointments()).single;
      expect(await db.cancelAppointment(item.id), isTrue);
      api.submitHold!.complete();
      await uploading;

      expect((await db.appointments()).single.status, BookingStatus.cancelling);
      final requestId = api.sent.single.id;
      expect(api.sent.single.cancel, isFalse);

      await worker.run();

      expect(api.sent.last.cancel, isTrue);
      expect(api.sent.last.id, requestId);
      expect(await db.appointments(), isEmpty);
    },
  );

  test(
    'expired requests need a new slot and ignore a late confirmation',
    () async {
      final db = Practice(NativeDatabase.memory());
      addTearDown(db.close);
      final start = _tomorrow();
      await db.createAppointment('Demo', start, sync: true, patientId: 1);
      final initial = (await db.reservationRequests(Site.center)).single;
      await db.applyReservation(initial, ReservationReply.expired);
      final item = (await db.appointments()).single;
      expect(item.status, BookingStatus.expired);
      final blocked = start.add(const Duration(minutes: 30));
      await db.createAppointment('Andere', blocked, sync: false);
      expect(await db.retryAppointment(item, blocked), isFalse);
      expect(
        await db.retryAppointment(item, start.add(const Duration(hours: 1))),
        isTrue,
      );
      await db.applyReservation(initial, ReservationReply.confirmed);
      final retry = (await db.reservationRequests(Site.center)).single;
      expect(retry.id, isNot(initial.id));
      expect((await db.appointments()).last.patientId, 1);
      expect((await db.appointments()).last.status, BookingStatus.pending);
    },
  );

  testWidgets('compare sites, book offline and confirm after reconnect', (
    tester,
  ) async {
    final api = _Api();
    final c = _desk(api);
    await _calendar(tester, c);
    expect(find.text('19 frei'), findsOneWidget);
    expect(find.text('20 frei'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calendar-north')));
    await tester.pumpAndSettle();
    expect(c.read(sessionProvider).site, Site.north);
    api.offline = true;
    await tester.tap(find.text('Termin anlegen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Lokaler Titel');
    await tester.ensureVisible(find.text('08:00'));
    await tester.tap(find.text('08:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vormerken'));
    await tester.pumpAndSettle();
    expect(find.text('Vorgemerkt'), findsOneWidget);
    expect(find.byTooltip('Lokale Erinnerung'), findsNothing);
    expect(api.sent.single.site, 'north');
    expect(api.sent.single.toString(), isNot(contains('Lokaler Titel')));
    api.offline = false;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(api.sent.first, api.sent.last);
    expect(find.text('Bestätigt'), findsOneWidget);
    expect(find.byTooltip('Lokale Erinnerung'), findsOneWidget);
    expect(
      await c.read(databasesProvider)[Site.center]!.appointments(),
      isEmpty,
    );
    await _close(tester, c);
  });

  testWidgets('a conflict can be moved without losing title or profile', (
    tester,
  ) async {
    final api = _Api()..reply = ReservationReply.conflict;
    final c = _desk(api);
    final db = c.read(databaseProvider);
    await db.createAppointment(
      'Testtermin',
      _tomorrow(),
      sync: true,
      patientId: 1,
    );
    await _calendar(tester, c);
    expect(find.text('Zeit bereits belegt'), findsOneWidget);
    expect(find.byTooltip('Lokale Erinnerung'), findsNothing);
    api.reply = ReservationReply.confirmed;
    await tester.tap(find.text('Neue Zeit wählen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    expect(find.text('08:00'), findsNothing);
    await tester.ensureVisible(find.text('08:30'));
    await tester.tap(find.text('08:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vormerken'));
    await tester.pumpAndSettle();
    final saved = (await db.appointments()).single;
    expect(saved.title, 'Testtermin');
    expect(saved.patientId, 1);
    expect(saved.start.minute, 30);
    expect(saved.status, BookingStatus.confirmed);
    expect(api.sent.first.id, isNot(api.sent.last.id));
    await _close(tester, c);
  });
}
