import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/visits/handover.dart';
import 'package:mediflow/data/visits/handover_controller.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/visits/visits.dart';
import 'package:mediflow/features/team/handover.dart';

void main() {
  test('Version 12 öffnen und Übergabe nach zwei Neustarts lesen', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/old.db');
    Practice open() => Practice(NativeDatabase(file));
    final old = open();
    await old.checkIn(1, null, VisitArea.main, 'Test');
    await old.customStatement('DROP TABLE handovers');
    await old.customStatement('PRAGMA user_version=12');
    await old.close();
    final db = open();
    final items = await db.shiftItems();
    expect(items['Laufende Besuche'], hasLength(4));
    await db.createHandover('Früh', 'Hinweis', items);
    await db.customStatement('UPDATE tasks SET done=1');
    await db.close();
    final again = open();
    final h = (await again.shiftHistory()).single;
    expect(h.items, items);
    expect(h.note, 'Hinweis');
    expect((await again.shiftItems())['Offene Aufgaben'], isEmpty);
    await again.confirmHandover(h.id, 'Spät');
    await expectLater(
      again.confirmHandover(h.id, 'Test'),
      throwsFormatException,
    );
    await again.close();
    final last = open();
    addTearDown(last.close);
    expect((await last.shiftHistory()).single.confirmedBy, 'Spät');
    expect((await last.activeVisits()).single.stage, VisitStage.waiting);
  });
  test('Veraltete Vorschau, Konflikte und offene Bestätigungen', () async {
    final db = Practice(NativeDatabase.memory());
    addTearDown(db.close);
    final before = await db.shiftItems();
    await db.customStatement(
      "INSERT INTO appointments(title,start,booking_state) VALUES('Demo',1000,'pending')",
    );
    await db.customStatement(
      "UPDATE tickets SET conflict_stage='done' WHERE code='A12'",
    );
    await db.checkIn(1, null, VisitArea.main, 'Test');
    await db.customStatement('UPDATE visits SET dirty=2');
    await expectLater(
      db.createHandover('Früh', '', before),
      throwsFormatException,
    );
    final items = await db.shiftItems();
    expect(items['Ausstehende Bestätigungen'], hasLength(1));
    expect(items['Abgleich und Klärung'], hasLength(2));
    await expectLater(
      db.createHandover('Früh', 'x' * 501, items),
      throwsFormatException,
    );
    expect(await db.shiftHistory(), isEmpty);
  });
  test(
    'Standort und Sitzungswechsel trennen Verlauf und Berechtigungen',
    () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final auth = c.read(sessionProvider.notifier);
      auth.login(Site.center, Role.reception);
      final old = c.read(handoverProvider);
      final preview = await c.read(shiftPreviewProvider.future);
      await old.save('Test', preview);
      auth.switchSite(Site.north);
      expect(await c.read(historyProvider.future), isEmpty);
      await expectLater(old.save('', preview), throwsFormatException);
      auth.login(Site.center, Role.guest);
      expect(await c.read(historyProvider.future), isEmpty);
      await expectLater(
        c.read(handoverProvider).confirm(1),
        throwsFormatException,
      );
    },
  );
  testWidgets('Empfang kann Notiz hinterlegen und Übernahme bestätigen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 930);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).login(Site.center, Role.reception);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: HandoverScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Schlüssel prüfen');
    await tester.ensureVisible(find.text('Übergabe speichern'));
    await tester.tap(find.text('Übergabe speichern'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Übernahme offen'));
    await tester.tap(find.text('Übernahme offen'));
    await tester.pumpAndSettle();
    expect(find.text('Schlüssel prüfen'), findsOneWidget);
    await tester.ensureVisible(find.text('Übernahme bestätigen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Übernahme bestätigen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bestätigt von Empfang'), findsOneWidget);
  });
}
