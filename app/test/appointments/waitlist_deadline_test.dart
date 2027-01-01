import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/domain/booking_schedule.dart';

void main() {
  // Berlin is UTC+1 here. All expected instants come from the fixture.
  final slot = PracticeTime.at(2098, 1, 15, 8);
  for (final sample in [
    (
      name: '24h',
      sent: DateTime.utc(2098, 1, 13, 7),
      deadline: DateTime.utc(2098, 1, 14, 7),
      advance: true,
    ),
    (
      name: 'start',
      sent: DateTime.utc(2098, 1, 15, 5),
      deadline: DateTime.utc(2098, 1, 15, 7),
      advance: false,
    ),
  ]) {
    for (final offset in [-1, 0, 1]) {
      test('W-02 ${sample.name} offset ${offset}ms', () async {
        final db = Practice(NativeDatabase.memory());
        addTearDown(db.close);
        Future<int> enqueue(int patient) => db.addAppointmentWaitlistEntry(
          patientId: patient,
          title: 'Demo $patient',
          firstDate: slot,
          lastDate: slot,
          earliestMinute: 480,
          latestMinute: 480,
          durationMinutes: 30,
          staffId: null,
          createdAt: sample.sent.subtract(Duration(minutes: 3 - patient)),
        );

        final first = await enqueue(1);
        final second = await enqueue(2);
        await db.createAppointment('Demo', slot, sync: false);
        final original = (await db.appointments()).single;
        await db.cancelAppointment(original.id, sample.sent);
        final offer = (await db.activeWaitlistEntries()).first;
        expect(offer.id, first);
        expect(offer.state, AppointmentWaitlistState.offered);
        expect(
          offer.offerExpiresAt!.millisecondsSinceEpoch,
          sample.deadline.millisecondsSinceEpoch,
          reason: 'W02_DEADLINE_MISMATCH',
        );

        final now = sample.deadline.add(Duration(milliseconds: offset));
        final accepted = await db.confirmAppointmentWaitlistOffer(first, now);
        expect(accepted, offset < 0);
        expect(await db.confirmAppointmentWaitlistOffer(first, now), isFalse);
        final waiting = (await db.activeWaitlistEntries()).single;
        expect(waiting.id, second);
        final rows = await db.appointments();
        if (offset < 0) {
          expect(rows.single.status, BookingStatus.local);
          expect(rows.single.patientId, 1);
          expect(waiting.state, AppointmentWaitlistState.waiting);
        } else if (sample.advance) {
          expect(waiting.state, AppointmentWaitlistState.offered);
          expect(rows.single.status, BookingStatus.offered);
          expect(rows.single.patientId, 2);
        } else {
          expect(rows, isEmpty);
          expect(waiting.state, AppointmentWaitlistState.waiting);
        }
      });
    }
  }
}
