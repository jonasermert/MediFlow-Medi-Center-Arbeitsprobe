import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/visits/visit_sync.dart';
import 'package:mediflow/data/visits/visits.dart';
import 'session_fixture.dart';

void main() {
  test(
    'Zwei Empfangsplätze erkennen widersprüchliche Änderungen über Serverpod',
    () async {
      final a = ProviderContainer(), b = ProviderContainer();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await signInDemo(a, 'mitte');
      await signInDemo(b, 'mitte');
      final first = a.read(databaseProvider), second = b.read(databaseProvider);
      Future<List<VisitConflict>> sync(ProviderContainer desk) {
        final conn = desk.read(connectionProvider)!;
        return desk
            .read(databaseProvider)
            .exchangeVisits(
              Site.center,
              ({query, payload}) => conn.request(
                path: '/api/visits',
                query: query,
                payload: payload,
              ),
              () {},
            );
      }

      await first.checkIn(1, null, VisitArea.main, 'Test');
      final visit = (await first.activeVisits()).single;
      await sync(a);
      await sync(b);
      final copy = (await second.activeVisits()).singleWhere(
        (v) => v.id == visit.id,
      );
      await second.organize(copy, area: VisitArea.side);
      await first.advanceVisit(visit, VisitStage.called, 'Test');
      await sync(a);
      final conflict = (await sync(b)).single;
      expect(conflict.remote['stage'], 'called');
      expect(
        await second.mergeVisit(
          Site.center,
          conflict.remote,
          accept: conflict.local,
        ),
        isTrue,
      );
      expect((await sync(b)), isEmpty);
      expect(
        (await second.activeVisits())
            .singleWhere((v) => v.id == visit.id)
            .stage,
        VisitStage.called,
      );
    },
  );
}
