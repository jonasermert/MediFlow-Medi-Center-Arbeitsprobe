import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/visits/visit_controller.dart';
import 'package:mediflow/data/visits/visits.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/waiting_room/check_in.dart';

void main() {
  test(
    'Version 11 öffnen, Check-in speichern und nach Upgrade erneut lesen',
    () async {
      final dir = await Directory.systemTemp.createTemp();
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/old.db');
      final old = Practice(NativeDatabase(file));
      await old.customStatement('DROP TABLE handovers');
      await old.customStatement('DROP TABLE visits');
      await old.customStatement('PRAGMA user_version=11');
      await old.close();
      final db = Practice(NativeDatabase(file));
      await db.checkIn(1, null, VisitArea.main, 'Test');
      await db.close();
      final restored = Practice(NativeDatabase(file));
      addTearDown(restored.close);
      expect(await restored.patients(), hasLength(3));
      expect((await restored.activeVisits()).single.stage, VisitStage.waiting);
    },
  );
  test(
    'Termin, Besuch und Rücknahme sind atomar und gegen Doppelklicks geschützt',
    () async {
      final db = Practice(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        "INSERT INTO appointments(title,start,patient_id) VALUES('Demo',?,1)",
        [PracticeTime.now().millisecondsSinceEpoch],
      );
      await expectLater(
        db.checkIn(2, 1, VisitArea.main, 'Test'),
        throwsFormatException,
      );
      await db.checkIn(1, 1, VisitArea.side, 'Test');
      expect(
        (await db.appointments()).single.progress,
        AppointmentProgress.arrived,
      );
      await expectLater(
        db.checkIn(1, null, VisitArea.main, 'Test'),
        throwsFormatException,
      );
      final v = (await db.activeVisits()).single;
      await db.advanceVisit(v, VisitStage.voided, 'Test');
      expect(
        (await db.appointments()).single.progress,
        AppointmentProgress.scheduled,
      );
      await expectLater(
        db.advanceVisit(v, VisitStage.called, 'Test'),
        throwsFormatException,
      );
      await db.checkIn(1, 1, VisitArea.side, 'Test');
      for (final stage in [
        VisitStage.called,
        VisitStage.treating,
        VisitStage.done,
      ]) {
        await db.advanceVisit((await db.activeVisits()).single, stage, 'Test');
      }
      expect(await db.activeVisits(), isEmpty);
      expect(
        (await db.appointments()).single.progress,
        AppointmentProgress.completed,
      );
    },
  );
  test('Gäste und abgelöste Sitzungen dürfen nicht einchecken', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final auth = c.read(sessionProvider.notifier);
    auth.login(Site.center, Role.reception);
    final old = c.read(visitControllerProvider);
    auth.login(Site.north, Role.guest);
    await expectLater(
      old.arrive(1, null, VisitArea.side),
      throwsFormatException,
    );
    await expectLater(
      c.read(visitControllerProvider).arrive(1, null, VisitArea.side),
      throwsFormatException,
    );
  });
  testWidgets(
    'Spontanbesuch über Profilsuche und zweiten Wartebereich erfassen',
    (tester) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(sessionProvider.notifier).login(Site.center, Role.reception);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(home: Scaffold(body: VisitPanel())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check-in'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'mira');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mira Demo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Wartebereich 2'));
      await tester.tap(find.text('Wartebereich 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Einchecken'));
      await tester.pumpAndSettle();
      expect(find.text('Wartebereich 2 · 1 wartend'), findsOneWidget);
      expect(find.textContaining('Wartebereich 2 · seit'), findsOneWidget);
      expect(find.text('Ø Wartezeit · 0 Min.'), findsOneWidget);
      expect(find.text('Mira Demo'), findsNothing);
      expect(find.textContaining('W-'), findsOneWidget);
    },
  );
}
