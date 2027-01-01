// Run only with a fresh CI stack. This test writes the synthetic A13 fixture.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/sync/ticket_store.dart';
import 'package:mediflow/features/waiting_room/queue.dart';
import 'package:mediflow/features/waiting_room/sync.dart';

import 'session_fixture.dart';

void main() {
  test('two device databases reconcile a conflict through Serverpod', () async {
    // Make two local edits with networking disabled, then restart this desk.
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/second.sqlite');
    final offline = Practice(NativeDatabase(file));
    final disconnected = ProviderContainer(
      overrides: [
        serverModeProvider.overrideWithValue(false),
        databaseProvider.overrideWithValue(offline),
        ticketApiProvider.overrideWithValue(null),
      ],
    );
    try {
      disconnected
          .read(sessionProvider.notifier)
          .login(Site.center, Role.reception);
      await disconnected.read(queueProvider.future);
      final queue = disconnected.read(queueProvider.notifier);
      await queue.advance('A13');
      await queue.advance('A13');
      expect(disconnected.read(queueSyncProvider).phase, SyncPhase.local);
    } finally {
      disconnected.dispose();
      await offline.close();
    }

    ProviderContainer device(Practice db) {
      // The workflow enables the production client via MEDIFLOW_SYNC.
      final c = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(db.close);
      addTearDown(c.dispose);
      return c;
    }

    final a = device(Practice(NativeDatabase.memory()));
    final b = device(Practice(NativeDatabase(file)));
    await signInDemo(a, 'leitung');
    await signInDemo(b, 'leitung');
    final api = a.read(ticketApiProvider)!;
    final north = await api.fetch('north');
    final first = a.read(queueSyncProvider.notifier);
    await first.run();
    expect(a.read(queueSyncProvider).phase, SyncPhase.online);
    expect((await a.read(queueProvider.future))['A13'], Stage.waiting);
    await a.read(queueProvider.notifier).advance('A13');
    await first.run();
    expect(a.read(queueSyncProvider).pending, isEmpty);

    // Directly exercise the HTTP 409 path as well as pull-time detection.
    final conflict = await api.write('center', (
      code: 'A13',
      stage: 'done',
      version: 0,
    ));
    expect(conflict, (code: 'A13', stage: 'called', version: 1));

    final local = b.read(databaseProvider);
    expect((await local.tickets())['A13'], 'done');
    final second = b.read(queueSyncProvider.notifier);
    await second.run();
    final row = b.read(queueSyncProvider).conflicts.single;
    expect(row.conflict, conflict);
    await second.resolve(row, useServer: false);
    expect(b.read(queueSyncProvider).pending, isEmpty);
    await first.run();
    expect((await a.read(queueProvider.future))['A13'], Stage.done);
    final records = await local.ticketRecords();
    expect(records.singleWhere((r) => r.local.code == 'A13').local.version, 2);
    expect(await api.fetch('north'), north);
  });
}
