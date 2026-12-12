// Run against the disposable Serverpod stack with MEDIFLOW_SYNC enabled.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/reservation_api.dart';
import 'package:mediflow/data/reservation_store.dart';
import 'package:mediflow/data/reservation_sync.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';

import 'session_fixture.dart';

void main() {
  test('two offline clients race for one slot, resolve and cancel', () async {
    final slot = PracticeTime.at(2098, 4, 5, 9);
    final desks = [ProviderContainer(), ProviderContainer()];
    for (final c in desks) {
      addTearDown(c.dispose);
      await signInDemo(c, 'leitung');
      await c
          .read(databaseProvider)
          .createAppointment(
            'Lokaler Testtitel',
            slot,
            sync: true,
            patientId: 1,
          );
    }
    Future<Appointment> item(ProviderContainer c) async =>
        (await c.read(databaseProvider).appointments()).single;
    Future<void> run(ProviderContainer c) =>
        c.read(reservationSyncProvider.notifier).run();

    await Future.wait(desks.map(run));
    final requests = await Future.wait(desks.map(item));
    expect(
      requests.map((t) => t.status),
      unorderedEquals([BookingStatus.confirmed, BookingStatus.conflict]),
    );
    final index = requests.indexWhere(
      (t) => t.status == BookingStatus.confirmed,
    );
    final winner = desks[index];
    final other = desks[1 - index];
    final api = winner.read(reservationApiProvider)!;
    final occupied = await api.occupied(slot);
    expect(occupied['center'], {'2098-04-05T09:00'});
    expect(occupied['north'], isEmpty);

    final next = slot.add(const Duration(minutes: 30));
    final conflict = await item(other);
    expect(
      await other.read(workspaceProvider).retryBooking(conflict, next),
      isTrue,
    );
    await run(other);
    final moved = await item(other);
    expect(moved.status, BookingStatus.confirmed);
    expect(moved.patientId, 1);
    expect(moved.title, conflict.title);
    expect((await api.occupied(slot))['center'], {
      slotKey(slot),
      slotKey(next),
    });

    expect(
      await winner.read(workspaceProvider).cancel(requests[index].id),
      isTrue,
    );
    await run(winner);
    expect(await winner.read(databaseProvider).appointments(), isEmpty);
    expect((await api.occupied(slot))['center'], {slotKey(next)});
  });
}
