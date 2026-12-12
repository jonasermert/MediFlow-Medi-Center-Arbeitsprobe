import 'package:drift/drift.dart';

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
  int? staffId,
  int durationMinutes,
  BookingStatus status,
});

void _checkSlot(DateTime slot, int durationMinutes) {
  if (slot.hour < 8 ||
      slot.hour >= 18 ||
      slot.minute % 30 != 0 ||
      slot.second != 0 ||
      slot.millisecond != 0 ||
      slot.microsecond != 0 ||
      !const {30, 60}.contains(durationMinutes) ||
      slot.hour * 60 + slot.minute + durationMinutes > 18 * 60) {
    throw const FormatException(
      'Expected a 30-minute grid slot with a 30- or 60-minute duration',
    );
  }
}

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
          staffId: row.readNullable<int>('staff_id'),
          start: DateTime.fromMillisecondsSinceEpoch(row.read<int>('start')),
          durationMinutes: row.read<int>('duration_minutes'),
          status: BookingStatus.values.byName(
            row.read<String>('booking_state'),
          ),
        ),
    ];
  }

  Future<Set<String>> occupiedSlots(DateTime day) async {
    final from = DateTime(day.year, day.month, day.day);
    final until = DateTime(day.year, day.month, day.day + 1);
    final rows = await customSelect(
      'SELECT start FROM appointments WHERE start >= ? AND start < ?',
      variables: [
        Variable.withInt(from.millisecondsSinceEpoch),
        Variable.withInt(until.millisecondsSinceEpoch),
      ],
    ).get();
    return {
      for (final row in rows)
        slotKey(DateTime.fromMillisecondsSinceEpoch(row.read<int>('start'))),
    };
  }

  Future<bool> createAppointment(
    String title,
    DateTime start, {
    required bool sync,
    int? patientId,
    int? staffId,
    int durationMinutes = 30,
  }) async {
    _checkSlot(start, durationMinutes);
    if (sync && durationMinutes != 30) {
      throw const FormatException(
        'Synchronized reservations must use 30-minute slots',
      );
    }
    return transaction(() async {
      final resourceFilter = staffId == null
          ? ''
          : ' AND (staff_id IS NULL OR staff_id = ?)';
      final conflicts = await customSelect(
        '''
        SELECT 1 FROM appointments
        WHERE start < ? AND start + duration_minutes * 60000 > ?$resourceFilter
        LIMIT 1
        ''',
        variables: [
          Variable.withInt(
            start.millisecondsSinceEpoch + durationMinutes * 60000,
          ),
          Variable.withInt(start.millisecondsSinceEpoch),
          if (staffId != null) Variable.withInt(staffId),
        ],
      ).get();
      if (conflicts.isNotEmpty) return false;
      await customStatement(
        """
        INSERT INTO appointments(title,start,patient_id,booking_state,request_id,requested_slot,staff_id,duration_minutes)
        VALUES (?,?,?,?,CASE WHEN ?=1 THEN lower(hex(randomblob(16))) END,?,?,?)
        ON CONFLICT DO NOTHING
      """,
        [
          title,
          start.millisecondsSinceEpoch,
          patientId,
          sync ? 'pending' : 'local',
          sync ? 1 : 0,
          sync ? slotKey(start) : null,
          staffId,
          durationMinutes,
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
    _checkSlot(start, item.durationMinutes);
    if (!item.status.needsNewTime && item.status != BookingStatus.local) {
      return false;
    }
    final resourceFilter = item.staffId == null
        ? ''
        : ' AND (staff_id IS NULL OR staff_id = ?)';
    final n = await customUpdate(
      """
      UPDATE appointments SET start=?, booking_state='pending',
        request_id=lower(hex(randomblob(16))), requested_slot=?
      WHERE id=? AND booking_state=? AND start=?
        AND NOT EXISTS(
          SELECT 1 FROM appointments
          WHERE start < ? AND start + duration_minutes * 60000 > ?
            AND id<>?$resourceFilter
        )
    """,
      variables: [
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withString(slotKey(start)),
        Variable.withInt(item.id),
        Variable.withString(item.status.name),
        Variable.withInt(item.start.millisecondsSinceEpoch),
        Variable.withInt(
          start.millisecondsSinceEpoch + item.durationMinutes * 60000,
        ),
        Variable.withInt(start.millisecondsSinceEpoch),
        Variable.withInt(item.id),
        if (item.staffId != null) Variable.withInt(item.staffId!),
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
  ) => transaction(() async {
    if (request.cancel) {
      if (reply != ReservationReply.cancelled) throw const FormatException();
      await customStatement(
        "DELETE FROM appointments WHERE request_id=? AND booking_state='cancelling'",
        [request.id],
      );
    } else {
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
    await recordSuccessfulSync('reservations', DateTime.now());
  });
}
