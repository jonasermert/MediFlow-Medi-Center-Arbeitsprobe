import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/session.dart';
import 'package:mediflow/features/sync_overview.dart';

class _VersionFive extends Practice {
  _VersionFive(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      await customStatement(
        'CREATE TABLE migration_fixture(value TEXT NOT NULL)',
      );
    },
  );
}

void main() {
  test('migration 6 persists successful sync times after reopening', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/sync.sqlite');
    final old = _VersionFive(NativeDatabase(file));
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
