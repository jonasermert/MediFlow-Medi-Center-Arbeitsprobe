import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_store.dart'
    show ReservationStore;
import 'package:mediflow/data/appointments/reservation_sync.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/presentation/evidence.dart';
import 'package:mediflow/features/presentation/run.dart';
import 'package:mediflow/features/waiting_room/sync.dart';
import 'package:mediflow/main.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String label) =>
    _tap(tester, find.text(label));

Future<void> _start(WidgetTester tester, ProviderContainer app) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 760);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: app, child: const MediFlow()),
  );
  await tester.pumpAndSettle();
  await _press(tester, 'Präsentation starten');
}

void main() {
  test(
    'the tour uses real reservation transitions and keeps the original profile',
    () async {
      final year = PracticeTime.now().year + 1;
      final slots = TourReservations(PracticeTime.at(year, 12, 31, 23, 55));
      expect(slots.first, PracticeTime.at(year + 1, 1, 1, 9));
      final tour = createTourDesk(slots);
      addTearDown(tour.dispose);
      expect(tour.read(serverModeProvider), isFalse);
      expect(tour.read(connectionProvider), isNull);
      expect(tour.read(ticketApiProvider), isNull);
      final db = tour.read(databaseProvider);
      final workspace = tour.read(workspaceProvider);
      expect(
        await workspace.book('Rücksprache', slots.first, patientId: 1),
        isTrue,
      );
      final sync = tour.read(reservationSyncProvider.notifier);
      await sync.run();
      final initial = (await db.appointments()).single;
      expect(initial.status, BookingStatus.conflict);
      expect(await workspace.retryBooking(initial, slots.replacement), isTrue);
      await sync.run();
      final moved = (await db.appointments()).single;
      expect(moved.id, initial.id);
      expect(moved.title, initial.title);
      expect(moved.patientId, 1);
      expect(moved.start, slots.replacement);
      expect(moved.status, BookingStatus.confirmed);
    },
  );

  test('only the two reviewed mail examples are copied into the tour', () {
    final data =
        jsonDecode(
              File('../backend/knowledge/handbook.json').readAsStringSync(),
            )
            as List;
    expect(mailExamples.keys, unorderedEquals(Site.values));
    for (final entry in mailExamples.entries) {
      final sample = entry.value;
      final doc = data.singleWhere((row) => row['id'] == sample.id);
      expect(doc['site'], entry.key.name);
      expect(doc['managerOnly'], isFalse);
      expect(doc['title'], sample.title);
      expect(doc['revision'], sample.revision);
      expect(doc['sentences'], [sample.answer, sample.detail]);
    }
  });

  testWidgets(
    'a phone completes all five stations and shows historical measurements',
    (tester) async {
      final app = ProviderContainer();
      addTearDown(app.dispose);
      await _start(tester, app);
      expect(find.text('2 wartend · 1 aufgerufen'), findsOneWidget);
      await _press(tester, 'A12 aufrufen');
      expect(find.text('1 wartend · 2 aufgerufen'), findsOneWidget);
      await _press(tester, 'Aufruf zurücknehmen');
      expect(find.text('2 wartend · 1 aufgerufen'), findsOneWidget);
      await _press(tester, 'Weiter');
      await _press(tester, '09:00 vormerken');
      expect(find.text('Zeit bereits belegt'), findsOneWidget);
      await _press(tester, '09:30 anfragen');
      expect(find.text('Bestätigt'), findsOneWidget);
      expect(find.textContaining('Profil #1'), findsOneWidget);
      await _press(tester, 'Weiter');
      await _press(tester, 'An Nora Demo übergeben');
      await _press(tester, 'Aufgabe abschließen');
      expect(find.text('Erledigt · Nora Demo'), findsOneWidget);
      await _tap(tester, find.byTooltip('Vorige Station'));
      expect(find.text('09:30 Uhr'), findsOneWidget);
      await _press(tester, 'Weiter');
      expect(find.text('Erledigt · Nora Demo'), findsOneWidget);
      await _press(tester, 'Weiter');
      await _press(tester, 'Quelle · M-02');
      expect(find.textContaining('13:15 Uhr'), findsOneWidget);
      await _press(tester, 'Nord');
      expect(find.textContaining('14:30 Uhr'), findsOneWidget);
      expect(find.text('Quelle · M-02'), findsNothing);
      await _press(tester, 'Weiter');
      expect(find.text('1 h 11 min 39 s'), findsOneWidget);
      final rasterTime = find.text('PR 9 · 34,62 ms');
      await tester.ensureVisible(rasterTime);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('PR 9, 34,62 Millisekunden')),
        findsOneWidget,
      );
      await _press(tester, 'Datenbankzeiten · PR 13');
      expect(find.text('1.000 Profile laden'), findsOneWidget);
      await _press(tester, 'Beenden');
      expect(find.text('Demo starten'), findsOneWidget);
      expect(app.read(sessionProvider).role, isNull);
    },
  );

  testWidgets('reset is scoped, cancellable and restores synthetic rows', (
    tester,
  ) async {
    final app = ProviderContainer();
    addTearDown(app.dispose);
    final original = app.read(databaseProvider);
    await original.setStage('A12', 'done');
    await original.save('Bestehendes Demoprofil');
    await _start(tester, app);
    await _press(tester, 'A12 aufrufen');
    await _press(tester, 'Weiter');
    await _press(tester, '09:00 vormerken');
    await _tap(tester, find.byTooltip('Rundgang zurücksetzen'));
    await _press(tester, 'Abbrechen');
    expect(find.text('Zeit bereits belegt'), findsOneWidget);
    await _tap(tester, find.byTooltip('Rundgang zurücksetzen'));
    await _press(tester, 'Zurücksetzen');
    expect(find.text('A12 aufrufen'), findsOneWidget);
    await _press(tester, 'Weiter');
    expect(find.text('Noch keine Vormerkung'), findsOneWidget);
    await _tap(tester, find.byTooltip('Präsentation schließen'));
    expect((await original.tickets())['A12'], 'done');
    expect(
      (await original.patients()).lastWhere((p) => p.id == 4).name,
      'Bestehendes Demoprofil',
    );
    expect(await original.appointments(), isEmpty);
  });

  testWidgets(
    'server login opens an offline tour without accessing its databases',
    (tester) async {
      final app = ProviderContainer(
        overrides: [
          serverModeProvider.overrideWithValue(true),
          databasesProvider.overrideWith(
            (_) => throw StateError('Unexpected database access'),
          ),
        ],
      );
      addTearDown(app.dispose);
      await _start(tester, app);
      tester.view.physicalSize = const Size(900, 600);
      await tester.pumpAndSettle();
      await _press(tester, 'A12 aufrufen');
      await _tap(tester, find.byTooltip('Station wählen'));
      await _press(tester, '5 · Messwerte');
      expect(find.text('1 h 11 min 39 s'), findsOneWidget);
      await _tap(tester, find.byTooltip('Station wählen'));
      await _press(tester, '1 · Warteliste');
      expect(find.text('Aufruf zurücknehmen'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Anmelden'), findsOneWidget);
      expect(app.read(sessionProvider).role, isNull);
      expect(app.read(connectionProvider), isNull);
    },
  );
}
