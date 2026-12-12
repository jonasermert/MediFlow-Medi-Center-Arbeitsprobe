import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/reservation_api.dart';
import 'package:mediflow/data/reservation_store.dart';
import 'package:mediflow/data/reservation_sync.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/features/appointments.dart';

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

ProviderContainer _desk(_Api api) {
  final c = ProviderContainer(
    overrides: [reservationApiProvider.overrideWithValue(api)],
  );
  addTearDown(c.dispose);
  c.read(sessionProvider.notifier).login(Site.center, Role.reception);
  return c;
}

DateTime _tomorrow() {
  final today = DateTime.now();
  return DateTime(today.year, today.month, today.day + 1, 8);
}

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
      expect(item.patientId, 7);
      expect(await db.reservationRequests(Site.center), isEmpty);
      expect(await db.retryAppointment(item, start), isTrue);
      final request = (await db.reservationRequests(Site.center)).single;
      expect(request.id, matches(r'^[0-9a-f]{32}$'));
      await db.close();
      final opened = Practice(NativeDatabase(file));
      addTearDown(opened.close);
      expect((await opened.reservationRequests(Site.center)).single, request);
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
