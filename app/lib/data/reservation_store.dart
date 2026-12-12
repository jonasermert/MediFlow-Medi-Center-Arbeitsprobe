import 'package:drift/drift.dart';

import '../domain/booking_schedule.dart';
import 'practice.dart';
import 'reservation_api.dart';
import 'session.dart';

enum BookingStatus {
  local('Nur lokal'),
  pending('Vorgemerkt'),
  confirmed('Bestätigt'),
  conflict('Zeit bereits belegt'),
  expired('Zeit verstrichen'),
  cancelling('Absage ausstehend');

  const BookingStatus(this.label);
  final String label;
  bool get needsNewTime => this == conflict || this == expired;
  bool get scheduled => this == local || this == confirmed;
}

typedef Appointment = ({
  int id,
  String title,
  DateTime start,
  int? patientId,
  BookingStatus status,
});

DateTime _start(QueryRow row) => PracticeTime.inBerlin(
  DateTime.fromMillisecondsSinceEpoch(row.read<int>('start'), isUtc: true),
);

extension ReservationStore on Practice {
  Future<List<Appointment>> appointments() async {
    final rows = await customSelect(
      'SELECT * FROM appointments ORDER BY start',
    ).get();
    return [
      for (final row in rows)
        (
          id: row.read<int>('id'),
          title: row.read<String>('title'),
          patientId: row.readNullable<int>('patient_id'),
          start: _start(row),
          status: BookingStatus.values.byName(
            row.read<String>('booking_state'),
          ),
        ),
    ];
  }

  Future<Set<String>> occupiedSlots(DateTime day) async {
    final from = PracticeTime.midnight(day);
    final until = PracticeTime.midnight(day, offset: 1);
    final rows = await customSelect(
      'SELECT start FROM appointments WHERE start >= ? AND start < ?',
      variables: [
        Variable.withInt(from.millisecondsSinceEpoch),
        Variable.withInt(until.millisecondsSinceEpoch),
      ],
    ).get();
    return {for (final row in rows) slotKey(_start(row))};
  }

  Future<bool> createAppointment(
    String title,
    DateTime start, {
    required bool sync,
    int? patientId,
  }) async {
    return transaction(() async {
      if (!appointmentSchedule.canBook(start, PracticeTime.now())) return false;
      await customStatement(
        """
        INSERT INTO appointments(title,start,patient_id,booking_state,request_id,requested_slot)
        VALUES (?,?,?,?,CASE WHEN ?=1 THEN lower(hex(randomblob(16))) END,?)
        ON CONFLICT(start) DO NOTHING
      """,
        [
          title,
          start.millisecondsSinceEpoch,
          patientId,
          sync ? 'pending' : 'local',
          sync ? 1 : 0,
          sync ? slotKey(start) : null,
        ],
      );
      return (await customSelect(
            'SELECT changes() AS n',
          ).getSingle()).read<int>('n') ==
          1;
    });
  }

  /// Reuse local title and profile. A rejected request ID is never recycled.
  Future<bool> retryAppointment(Appointment item, DateTime start) async {
    if (!appointmentSchedule.canBook(start, PracticeTime.now())) return false;
    if (!item.status.needsNewTime && item.status != BookingStatus.local) {
      return false;
    }
    final n = await customUpdate(
      """
      UPDATE appointments SET start=?, booking_state='pending',
        request_id=lower(hex(randomblob(16))), requested_slot=?
      WHERE id=? AND booking_state=? AND start=?
        AND NOT EXISTS(SELECT 1 FROM appointments WHERE start=? AND id<>?)
    """,
      variables: [
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withString(slotKey(start)),
        Variable.withInt(item.id),
        Variable.withString(item.status.name),
        Variable.withInt(item.start.millisecondsSinceEpoch),
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withInt(item.id),
      ],
    );
    return n == 1;
  }

  /// An unacknowledged request may have reached PostgreSQL. Reuse its ID
  /// for cancellation before releasing the slot on the device.
  Future<bool> cancelAppointment(int id) => transaction(() async {
    final count = await customUpdate(
      """
      UPDATE appointments SET booking_state='cancelling'
      WHERE id=? AND booking_state IN ('pending','confirmed','cancelling')
    """,
      variables: [Variable.withInt(id)],
    );
    if (count == 0) {
      await customStatement('DELETE FROM appointments WHERE id=?', [id]);
    }
    return count != 0;
  });

  Future<List<ReservationRequest>> reservationRequests(Site site) async {
    final rows = await customSelect("""
      SELECT request_id,requested_slot,booking_state FROM appointments
      WHERE booking_state IN ('pending','cancelling') ORDER BY booking_state,id
    """).get();
    return [
      for (final r in rows)
        (
          id: r.read<String>('request_id'),
          site: site.name,
          slot: r.read<String>('requested_slot'),
          cancel: r.read<String>('booking_state') == 'cancelling',
        ),
    ];
  }

  Future<void> applyReservation(
    ReservationRequest request,
    ReservationReply reply,
  ) async {
    if (request.cancel) {
      if (reply != ReservationReply.cancelled) throw const FormatException();
      await customStatement(
        "DELETE FROM appointments WHERE request_id=? AND booking_state='cancelling'",
        [request.id],
      );
      return;
    }
    final status = switch (reply) {
      ReservationReply.confirmed => BookingStatus.confirmed,
      ReservationReply.expired => BookingStatus.expired,
      ReservationReply.conflict ||
      ReservationReply.cancelled => BookingStatus.conflict,
    };
    await customStatement(
      "UPDATE appointments SET booking_state=? WHERE request_id=? AND booking_state='pending'",
      [status.name, request.id],
    );
  }
}
