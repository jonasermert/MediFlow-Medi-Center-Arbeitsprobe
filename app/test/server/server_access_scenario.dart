import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/sync/demo_http.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_sync.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/dashboard/guest_summary.dart';
import 'package:mediflow/features/waiting_room/sync.dart';

import 'session_fixture.dart';

void main() {
  test(
    'reception can only sync its own practice and logout clears access',
    () async {
      final desk = ProviderContainer();
      addTearDown(desk.dispose);
      final controller = desk.read(sessionProvider.notifier);
      expect(
        () => controller.login(Site.center, Role.manager),
        throwsStateError,
      );
      await signInDemo(desk, 'nord');
      expect(desk.read(sessionProvider).role, Role.reception);
      expect(desk.read(sessionProvider).site, Site.north);
      expect(() => controller.switchSite(Site.center), throwsStateError);
      await controller.checkOnResume();
      final tickets = desk.read(ticketApiProvider)!;
      expect(await tickets.fetch('north'), hasLength(3));
      await controller.logout();
      expect(desk.read(sessionProvider).role, isNull);
      expect(desk.read(connectionProvider), isNull);
      await expectLater(tickets.fetch('north'), throwsA(isA<AccessDenied>()));
    },
  );

  test(
    'guest only reads site counts and a denied response ends the session',
    () async {
      final desk = ProviderContainer();
      addTearDown(desk.dispose);
      await signInDemo(desk, 'gast');
      final session = desk.read(sessionProvider);
      expect(session.summaryOnly, isTrue);
      expect(session.canEdit, isFalse);
      expect(() => desk.read(databaseProvider), throwsA(anything));
      expect(desk.read(reservationSyncProvider).busy, isFalse);
      final connection = desk.read(connectionProvider)!;
      final summary = await desk.read(guestSummaryProvider.future);
      expect(summary.waiting + summary.called + summary.completed, 3);
      await expectLater(
        connection.request(path: '/api/queue', query: {'site': 'center'}),
        throwsA(isA<AccessDenied>().having((e) => e.status, 'status', 403)),
      );
      expect(desk.read(sessionProvider).role, isNull);
    },
  );
}
