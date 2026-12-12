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

enum AppointmentSeriesScope { single, fromOccurrence, allFuture }

typedef Appointment = ({
  int id,
  String title,
  DateTime start,
  int? patientId,
  int? staffId,
  int durationMinutes,
  BookingStatus status,
  String? seriesId,
  int? seriesIndex,
  int? seriesCount,
});

class _AppointmentConflict implements Exception {
  const _AppointmentConflict();
}

DateTime _weeklyOccurrence(DateTime anchor, int weekOffset) => DateTime(
  anchor.year,
  anchor.month,
  anchor.day + weekOffset * 7,
  anchor.hour,
  anchor.minute,
);

Appointment _appointmentFromRow(QueryRow row) => (
  id: row.read<int>('id'),
  title: row.read<String>('title'),
  patientId: row.readNullable<int>('patient_id'),
  staffId: row.readNullable<int>('staff_id'),
  start: DateTime.fromMillisecondsSinceEpoch(row.read<int>('start')),
  durationMinutes: row.read<int>('duration_minutes'),
  status: BookingStatus.values.byName(row.read<String>('booking_state')),
  seriesId: row.readNullable<String>('series_id'),
  seriesIndex: row.readNullable<int>('series_index'),
  seriesCount: row.readNullable<int>('series_count'),
);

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
    return [for (final row in rows) _appointmentFromRow(row)];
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

  Future<bool> createAppointmentSeries(
    String title,
    DateTime start, {
    required int count,
    int? patientId,
    int? staffId,
    int durationMinutes = 30,
  }) async {
    if (count < 2 || count > 12) {
      throw const FormatException('A series must contain 2 to 12 appointments');
    }
    final starts = [
      for (var index = 0; index < count; index++)
        _weeklyOccurrence(start, index),
    ];
    for (final occurrence in starts) {
      _checkSlot(occurrence, durationMinutes);
    }

    try {
      return await transaction(() async {
        final seriesId = (await customSelect(
          'SELECT lower(hex(randomblob(16))) AS id',
        ).getSingle()).read<String>('id');
        for (var index = 0; index < starts.length; index++) {
          await _insertLocalAppointment(
            title: title,
            start: starts[index],
            patientId: patientId,
            staffId: staffId,
            durationMinutes: durationMinutes,
            seriesId: seriesId,
            seriesIndex: index + 1,
            seriesCount: count,
          );
        }
        return true;
      });
    } on _AppointmentConflict {
      return false;
    }
  }

  Future<void> _insertLocalAppointment({
    int? id,
    required String title,
    required DateTime start,
    required int? patientId,
    required int? staffId,
    required int durationMinutes,
    required String? seriesId,
    required int? seriesIndex,
    required int? seriesCount,
  }) async {
    await customStatement(
      '''
      INSERT INTO appointments(
        id,title,start,patient_id,booking_state,request_id,requested_slot,
        staff_id,duration_minutes,series_id,series_index,series_count
      ) VALUES (?,?,?,?,'local',NULL,NULL,?,?,?,?,?)
      ''',
      [
        id,
        title,
        start.millisecondsSinceEpoch,
        patientId,
        staffId,
        durationMinutes,
        seriesId,
        seriesIndex,
        seriesCount,
      ],
    );
    if ((await customSelect(
          'SELECT changes() AS n',
        ).getSingle()).read<int>('n') !=
        1) {
      throw const _AppointmentConflict();
    }
  }

  Future<bool> updateLocalAppointment(
    Appointment item, {
    required String title,
    required DateTime start,
    required int? patientId,
    required int? staffId,
    required int durationMinutes,
    required AppointmentSeriesScope scope,
  }) async {
    _checkSlot(start, durationMinutes);
    if (item.status != BookingStatus.local || title.trim().isEmpty) {
      return false;
    }

    final seriesId = item.seriesId;
    if (seriesId == null && scope != AppointmentSeriesScope.single) {
      return false;
    }

    try {
      return await transaction(() async {
        final allItems = seriesId == null
            ? await customSelect(
                "SELECT * FROM appointments WHERE id=? AND booking_state='local'",
                variables: [Variable.withInt(item.id)],
              ).get()
            : await customSelect(
                "SELECT * FROM appointments WHERE series_id=? AND booking_state='local' ORDER BY series_index",
                variables: [Variable.withString(seriesId)],
              ).get();
        final appointments = [
          for (final row in allItems) _appointmentFromRow(row),
        ];
        final selected = appointments.where((value) => value.id == item.id);
        if (selected.length != 1 ||
            selected.single.start != item.start ||
            selected.single.seriesIndex != item.seriesIndex) {
          return false;
        }

        final targets = switch (scope) {
          AppointmentSeriesScope.single => [selected.single],
          AppointmentSeriesScope.fromOccurrence =>
            appointments
                .where((value) => value.seriesIndex! >= item.seriesIndex!)
                .toList(),
          AppointmentSeriesScope.allFuture =>
            appointments
                .where((value) => value.start.isAfter(DateTime.now()))
                .toList(),
        };
        if (targets.isEmpty || !targets.any((value) => value.id == item.id)) {
          return false;
        }

        final updates = <Appointment>[];
        for (final target in targets) {
          final proposedStart =
              seriesId == null || scope == AppointmentSeriesScope.single
              ? start
              : _weeklyOccurrence(
                  start,
                  target.seriesIndex! - item.seriesIndex!,
                );
          if (scope == AppointmentSeriesScope.allFuture &&
              proposedStart.isBefore(DateTime.now())) {
            return false;
          }
          _checkSlot(proposedStart, durationMinutes);
          updates.add((
            id: target.id,
            title: title.trim(),
            start: proposedStart,
            patientId: patientId,
            staffId: staffId,
            durationMinutes: durationMinutes,
            status: target.status,
            seriesId: target.seriesId,
            seriesIndex: target.seriesIndex,
            seriesCount: target.seriesCount,
          ));
        }

        for (final target in targets) {
          final deleted = await customUpdate(
            "DELETE FROM appointments WHERE id=? AND booking_state='local'",
            variables: [Variable.withInt(target.id)],
          );
          if (deleted != 1) throw const _AppointmentConflict();
        }
        for (final update in updates) {
          await _insertLocalAppointment(
            id: update.id,
            title: update.title,
            start: update.start,
            patientId: update.patientId,
            staffId: update.staffId,
            durationMinutes: update.durationMinutes,
            seriesId: update.seriesId,
            seriesIndex: update.seriesIndex,
            seriesCount: update.seriesCount,
          );
        }
        return true;
      });
    } on _AppointmentConflict {
      return false;
    }
  }

  Future<bool> cancelAppointmentSeries(
    Appointment item,
    AppointmentSeriesScope scope,
  ) async {
    final seriesId = item.seriesId;
    if (seriesId == null) return cancelAppointment(item.id);
    if (item.status != BookingStatus.local) return false;

    return transaction(() async {
      final selected = await customSelect(
        "SELECT id FROM appointments WHERE id=? AND series_id=? AND start=? AND booking_state='local'",
        variables: [
          Variable.withInt(item.id),
          Variable.withString(seriesId),
          Variable.withInt(item.start.millisecondsSinceEpoch),
        ],
      ).get();
      if (selected.isEmpty) return false;

      final now = DateTime.now().millisecondsSinceEpoch;
      final (where, values) = switch (scope) {
        AppointmentSeriesScope.single => (
          'id=? AND start>=?',
          <Variable>[
            Variable.withInt(item.id),
            Variable.withInt(now),
            Variable.withString(seriesId),
          ],
        ),
        AppointmentSeriesScope.fromOccurrence => (
          'series_index>=? AND start>=?',
          <Variable>[
            Variable.withInt(item.seriesIndex!),
            Variable.withInt(now),
            Variable.withString(seriesId),
          ],
        ),
        AppointmentSeriesScope.allFuture => (
          'start>=?',
          <Variable>[Variable.withInt(now), Variable.withString(seriesId)],
        ),
      };
      return (await customUpdate(
            "DELETE FROM appointments WHERE $where AND series_id=? AND booking_state='local'",
            variables: values,
          )) >
          0;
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
