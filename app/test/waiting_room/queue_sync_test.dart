import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/sync/ticket_api.dart';
import 'package:mediflow/data/sync/ticket_store.dart';
import 'package:mediflow/features/waiting_room/queue.dart';
import 'package:mediflow/features/waiting_room/screen.dart';
import 'package:mediflow/features/waiting_room/sync.dart';

class _VersionThree extends Practice {
  _VersionThree(super.executor);
  @override
  int get schemaVersion => 3;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE appointments(id INTEGER PRIMARY KEY, start INTEGER NOT NULL UNIQUE, title TEXT NOT NULL, patient_id INTEGER)',
      );
      await customStatement(
        'CREATE TABLE tickets(code TEXT PRIMARY KEY, stage TEXT NOT NULL)',
      );
      await customStatement(
        "INSERT INTO tickets VALUES ('A12','called'),('A13','waiting'),('B04','called')",
      );
    },
  );
}

TicketVersion ticket(String stage, int version) =>
    (code: 'A12', stage: stage, version: version);

class _Api implements TicketApi {
  TicketVersion current = ticket('waiting', 0);
  bool offline = false;
  int reads = 0;
  int writes = 0;
  Completer<void>? hold;
  final entered = Completer<void>();

  @override
  Future<List<TicketVersion>> fetch(String site) async {
    reads++;
    if (!entered.isCompleted) entered.complete();
    await hold?.future;
    if (offline) throw const SocketException('offline');
    return [current];
  }

  @override
  Future<TicketVersion> write(String site, TicketVersion row) async {
    writes++;
    if (row.version == current.version && row.stage != current.stage) {
      current = ticket(row.stage, current.version + 1);
    }
    return current;
  }
}

ProviderContainer _container(_Api api) {
  final container = ProviderContainer(
    overrides: [ticketApiProvider.overrideWithValue(api)],
  );
  addTearDown(container.dispose);
  container.read(sessionProvider.notifier).login(Site.center, Role.reception);
  return container;
}

Future<void> _showRoom(WidgetTester tester, ProviderContainer c) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(home: WaitingRoom()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'v3 migration preserves local edits and durable conflict decisions',
    () async {
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/queue.sqlite');
      final old = _VersionThree(NativeDatabase(file));
      expect((await old.tickets())['A12'], 'called');
      await old.close();
      final db = Practice(NativeDatabase(file));
      final dirty = (await db.ticketRecords()).where((t) => t.pending);
      expect(dirty.single.local, ticket('called', 0));
      await db.mergeTickets([ticket('done', 1)]);
      await db.close();
      final reopened = Practice(NativeDatabase(file));
      final conflict = (await reopened.ticketRecords()).first;
      expect(conflict.local, ticket('called', 0));
      expect(conflict.conflict, ticket('done', 1));
      expect(
        await reopened.setStage('A12', 'done', protectConflict: true),
        isFalse,
      );
      await reopened.mergeTickets([ticket('waiting', 2)]);
      expect(await reopened.resolveTicket(conflict, useServer: true), isFalse);
      final latest = (await reopened.ticketRecords()).first;
      expect(await reopened.resolveTicket(latest, useServer: false), isTrue);
      await reopened.close();
      final check = Practice(NativeDatabase(file));
      addTearDown(check.close);
      final retry = (await check.ticketRecords()).first;
      expect(retry.local, ticket('called', 2));
      expect(retry.pending, isTrue);
      expect(retry.conflict, isNull);
    },
  );

  test(
    'undo during upload survives a late reply and a lost acknowledgement',
    () async {
      final db = Practice(NativeDatabase.memory());
      addTearDown(db.close);
      await db.setStage('A12', 'called');
      final sent = (await db.ticketRecords()).first.local;
      await db.setStage('A12', 'waiting');
      await db.mergeTickets([ticket('called', 1)], sent: sent);
      final retry = (await db.ticketRecords()).first;
      expect(retry.local, ticket('waiting', 1));
      expect(retry.pending, isTrue);
      await db.mergeTickets([ticket('waiting', 2)]);
      expect((await db.ticketRecords()).first.pending, isFalse);
      await db.mergeTickets([ticket('called', 1)], sent: sent);
      expect((await db.ticketRecords()).first.local, ticket('waiting', 2));
    },
  );

  test('site change discards a late response and guests never sync', () async {
    final api = _Api()
      ..current = ticket('done', 3)
      ..hold = Completer<void>();
    final c = _container(api);
    final center = c.read(databaseProvider);
    final running = c.read(queueSyncProvider.notifier).run();
    await api.entered.future;
    c.read(sessionProvider.notifier).login(Site.north, Role.guest);
    expect(c.read(queueSyncProvider).phase, SyncPhase.local);
    api.hold!.complete();
    await running;
    await c.read(queueSyncProvider.notifier).run();
    await c.read(queueProvider.future);
    await c.read(queueProvider.notifier).advance('A12');
    expect(api.reads, 1);
    expect(api.writes, 0);
    expect((await center.tickets())['A12'], 'waiting');
    expect((await c.read(databaseProvider).tickets())['A12'], 'waiting');
  });

  testWidgets('offline edits retry automatically with backoff and converge', (
    tester,
  ) async {
    final api = _Api()..offline = true;
    final c = _container(api);
    await _showRoom(tester, c);
    expect(find.text('Server nicht erreichbar'), findsOneWidget);
    expect(c.read(queueSyncProvider).retryIn, const Duration(seconds: 2));
    await tester.tap(find.byKey(const ValueKey('A12')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(c.read(queueSyncProvider).pending.single.local.stage, 'called');
    expect(c.read(queueSyncProvider).retryIn, const Duration(seconds: 4));
    api.offline = false;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(api.current, ticket('called', 1));
    expect(
      await c.read(databaseProvider).lastSuccessfulSync('tickets'),
      isNotNull,
    );
    expect(api.writes, 1);
    expect(find.text('Warteliste abgeglichen'), findsOneWidget);
    expect(c.read(queueSyncProvider).pending, isEmpty);
    api.current = ticket('done', 2);
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(c.read(queueProvider).requireValue['A12'], Stage.done);
    expect(c.read(queueProvider.notifier).canUndo, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    c.read(sessionProvider.notifier).logout();
    c.read(queueSyncProvider);
  });

  for (final useServer in [true, false]) {
    final action = useServer ? 'Server übernehmen' : 'Lokal behalten';
    testWidgets('conflict remains visible until choosing $action', (
      tester,
    ) async {
      final api = _Api()..current = ticket('done', 1);
      final c = _container(api);
      await c.read(databaseProvider).setStage('A12', 'called');
      await _showRoom(tester, c);
      expect(find.text('A12 · Konflikt'), findsOneWidget);
      expect(find.byKey(const ValueKey('A12')), findsNothing);
      await tester.tap(find.byTooltip('Jetzt abgleichen'));
      await tester.pumpAndSettle();
      expect(api.writes, 0);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(find.text('A12 · Konflikt'), findsNothing);
      expect(c.read(queueSyncProvider).pending, isEmpty);
      expect(api.writes, useServer ? 0 : 1);
      expect(api.current, useServer ? ticket('done', 1) : ticket('called', 2));
      expect(
        (await c.read(databaseProvider).tickets())['A12'],
        api.current.stage,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      c.read(sessionProvider.notifier).logout();
      c.read(queueSyncProvider);
    });
  }
}
