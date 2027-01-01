import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/visits/visits.dart';
import 'package:mediflow/data/visits/visit_sync.dart';

void main() {
  late Practice db;
  setUp(() async {
    db = Practice(NativeDatabase.memory());
    await db.checkIn(1, null, VisitArea.main, 'Test');
  });
  tearDown(() => db.close());
  test(
    'Wartezeit, Bereich, Vorrang, erneuter Aufruf und Nichterscheinen',
    () async {
      final v = (await db.activeVisits()).single;
      expect(averageWait([v], v.arrived.add(const Duration(minutes: 12))), 12);
      expect(v.minutesAt(v.arrived.subtract(const Duration(minutes: 1))), 0);
      await db.checkIn(2, null, VisitArea.main, 'Test');
      await db.organize(
        (await db.activeVisits()).firstWhere((a) => a.id != v.id),
        priority: true,
        area: VisitArea.side,
      );
      final first = (await db.activeVisits()).first;
      expect(first.area, VisitArea.side);
      await db.advanceVisit(first, VisitStage.called, 'Test');
      await db.advanceVisit(
        (await db.activeVisits()).first,
        VisitStage.called,
        'Test',
      );
      final recalled = (await db.activeVisits()).first;
      expect(recalled.calls, 2);
      expect(averageWait([recalled], v.arrived), isNull);
      await db.advanceVisit(recalled, VisitStage.absent, 'Test');
      expect((await db.activeVisits()).single.id, v.id);
    },
  );
  test('Offline-Änderung während einer Antwort bleibt im Ausgang', () async {
    final v = (await db.activeVisits()).single;
    await db.exchangeVisits(Site.center, ({query, payload}) async {
      if (payload != null) {
        expect(
          payload.keys,
          unorderedEquals([
            'id',
            'site',
            'stage',
            'area',
            'arrived',
            'priority',
            'calls',
            'revision',
          ]),
        );
        await db.organize(v, priority: true);
        return (200, <String, dynamic>{...payload, 'revision': 1});
      }
      return (200, <String, dynamic>{'site': 'center', 'visits': []});
    }, () {});
    final local = (await db.activeVisits()).single;
    expect(local.dirty, isTrue);
    expect(local.priority, isTrue);
    expect(local.revision, 1);
  });
  test('Konkurrierende Geräte behalten Konflikt bis zur Übernahme', () async {
    final v = (await db.activeVisits()).single;
    final remote = <String, dynamic>{
      ...visitPayload(Site.center, v),
      'stage': 'called',
      'calls': 1,
      'revision': 1,
    };
    final conflicts = await db.exchangeVisits(
      Site.center,
      ({query, payload}) async => payload != null
          ? (409, remote)
          : (
              200,
              <String, dynamic>{
                'site': 'center',
                'visits': [remote],
              },
            ),
      () {},
    );
    final local = (await db.activeVisits()).single;
    expect(local.conflict, isTrue);
    expect(local.stage, VisitStage.waiting);
    await expectLater(
      db.organize(local, priority: true),
      throwsFormatException,
    );
    expect(
      await db.mergeVisit(Site.center, remote, accept: conflicts.single.local),
      isTrue,
    );
    expect((await db.activeVisits()).single.stage, VisitStage.called);
    await expectLater(db.mergeVisit(Site.north, remote), throwsFormatException);
  });
  test(
    'Zweites Gerät erhält und schließt einen Besuch ohne Profilbezug',
    () async {
      final other = Practice(NativeDatabase.memory());
      addTearDown(other.close);
      final v = (await db.activeVisits()).single;
      final data = <String, dynamic>{
        ...visitPayload(Site.center, v),
        'revision': 1,
      };
      await other.mergeVisit(Site.center, data);
      expect((await other.activeVisits()).single.id, v.id);
      await other.mergeVisit(Site.center, {
        ...data,
        'revision': 2,
        'stage': 'done',
      });
      expect(await other.activeVisits(), isEmpty);
      expect(await other.mergeVisit(Site.center, data), isFalse);
    },
  );
}
