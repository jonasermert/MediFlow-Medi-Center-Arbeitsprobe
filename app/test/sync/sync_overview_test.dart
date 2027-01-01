import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/sync/sync_overview.dart';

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
      await customStatement(
        'CREATE TABLE migration_fixture(value TEXT NOT NULL)',
      );
    },
  );
}

void main() {
  test('migration 7 preserves sync receipts after reopening', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/sync.sqlite');
    final old = _VersionSix(NativeDatabase(file));
    await old.customStatement(
      "INSERT INTO migration_fixture(value) VALUES ('preserved')",
    );
    await old.close();

    final migrated = Practice(NativeDatabase(file));
    final syncedAt = DateTime(2026, 12, 12, 14);
    expect(await migrated.lastSuccessfulSync('tickets'), isNull);
    await migrated.recordSuccessfulSync('tickets', syncedAt);
    await migrated.close();

    final reopened = Practice(NativeDatabase(file));
    addTearDown(reopened.close);
    expect(await reopened.lastSuccessfulSync('tickets'), syncedAt);
    expect(
      (await reopened.customSelect('SELECT value FROM migration_fixture').get())
          .single
          .read<String>('value'),
      'preserved',
    );
  });

  test(
    'counts pending requests and cancellations across allowed sites',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(sessionProvider.notifier)
          .login(Site.center, Role.reception);
      final databases = container.read(databasesProvider);
      await databases[Site.center]!.customStatement(
        """
      INSERT INTO appointments(title,start,booking_state,request_id,requested_slot)
      VALUES (?, ?, 'pending', ?, ?)
      """,
        [
          'Fiktiver Termin',
          1800000000000,
          'request-center',
          '2027-01-15T08:00',
        ],
      );
      await databases[Site.north]!.customStatement(
        """
      INSERT INTO appointments(title,start,booking_state,request_id,requested_slot)
      VALUES (?, ?, 'cancelling', ?, ?)
      """,
        ['Fiktive Absage', 1800001800000, 'request-north', '2027-01-15T08:30'],
      );
      final syncedAt = DateTime(2026, 12, 12, 14);
      await databases[Site.north]!.recordSuccessfulSync(
        'reservations',
        syncedAt,
      );

      expect(await container.read(pendingReservationSummaryProvider.future), (
        requests: 2,
        cancellations: 1,
        lastSuccess: syncedAt,
      ));
    },
  );

  testWidgets('shows local-only status and withholds details from guests', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final session = container.read(sessionProvider.notifier);
    session.login(Site.center, Role.reception);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SyncOverviewScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lokale Demo'), findsOneWidget);
    expect(find.text('Nur auf diesem Gerät'), findsOneWidget);
    expect(find.textContaining('keine Serverübertragung'), findsOneWidget);

    session.login(Site.center, Role.guest);
    await tester.pumpAndSettle();

    expect(
      find.text('Für diese Übersicht ist ein Mitarbeitendenzugang nötig.'),
      findsOneWidget,
    );
    expect(find.textContaining('Terminreservierungen'), findsNothing);
  });
}
