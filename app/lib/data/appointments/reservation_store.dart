import 'package:drift/drift.dart';

import '../../domain/booking_schedule.dart';
import '../practice.dart';
import 'reservation_api.dart';
import '../auth/session.dart';

enum BookingStatus {
  local('Nur lokal'),
  pending('Vorgemerkt'),
  confirmed('Bestätigt'),
  conflict('Zeit bereits belegt'),
  expired('Zeit verstrichen'),
  cancelling('Absage ausstehend'),
  offered('Angebot aus Warteliste');

  const BookingStatus(this.label);
  final String label;
  bool get needsNewTime => this == conflict || this == expired;
  bool get scheduled => this == local || this == confirmed;
}

enum AppointmentProgress {
  scheduled('Geplant', 'scheduled'),
  arrived('Angekommen', 'arrived'),
  inProgress('In Bearbeitung', 'in_progress'),
  completed('Abgeschlossen', 'completed');

  const AppointmentProgress(this.label, this.storageValue);
  final String label;
  final String storageValue;

  static AppointmentProgress fromStorage(String value) =>
      values.singleWhere((progress) => progress.storageValue == value);
}

enum AppointmentWaitlistState {
  waiting,
  offered,
  accepted,
  declined,
  expired,
  cancelled,
}

enum AppointmentSeriesScope { single, fromOccurrence, allFuture }

typedef AppointmentWaitlistEntry = ({
  int id,
  int patientId,
  String title,
  DateTime firstDate,
  DateTime lastDate,
  int earliestMinute,
  int latestMinute,
  int durationMinutes,
  int? staffId,
  DateTime createdAt,
  AppointmentWaitlistState state,
  DateTime? offeredStart,
  DateTime? offerExpiresAt,
});

typedef Appointment = ({
  int id,
  String title,
  DateTime start,
  int? patientId,
  int? staffId,
  int durationMinutes,
  BookingStatus status,
  AppointmentProgress progress,
  String? seriesId,
  int? seriesIndex,
  int? seriesCount,
});

typedef AppointmentStatusChange = ({
  int id,
  int appointmentId,
  AppointmentProgress previous,
  AppointmentProgress next,
  String actor,
  DateTime changedAt,
});

class _AppointmentConflict implements Exception {
  const _AppointmentConflict();
}

DateTime _weeklyOccurrence(DateTime anchor, int weekOffset) {
  final day = PracticeTime.inBerlin(anchor);
  return PracticeTime.at(
    day.year,
    day.month,
    day.day + weekOffset * 7,
    day.hour,
    day.minute,
  );
}

Appointment _appointmentFromRow(QueryRow row) => (
  id: row.read<int>('id'),
  title: row.read<String>('title'),
  patientId: row.readNullable<int>('patient_id'),
  staffId: row.readNullable<int>('staff_id'),
  start: PracticeTime.fromEpoch(row.read<int>('start')),
  durationMinutes: row.read<int>('duration_minutes'),
  status: BookingStatus.values.byName(row.read<String>('booking_state')),
  progress: AppointmentProgress.fromStorage(row.read<String>('progress_state')),
  seriesId: row.readNullable<String>('series_id'),
  seriesIndex: row.readNullable<int>('series_index'),
  seriesCount: row.readNullable<int>('series_count'),
);

void _checkSlot(DateTime slot, int durationMinutes) {
  if (!appointmentSchedule.fits(slot, durationMinutes)) {
    throw const FormatException('Outside the appointment grid');
  }
}

extension ReservationStore on Practice {
  Future<List<AppointmentWaitlistEntry>> activeWaitlistEntries() async {
    final rows = await customSelect("""
      SELECT w.*, a.start AS offered_start, a.offer_expires_at
      FROM appointment_waitlist w
      LEFT JOIN appointments a ON a.waitlist_entry_id=w.id
      WHERE w.state IN ('waiting','offered')
      ORDER BY w.created_at,w.id
    """).get();
    return [
      for (final row in rows)
        (
          id: row.read<int>('id'),
          patientId: row.read<int>('patient_id'),
          title: row.read<String>('title'),
          firstDate: PracticeTime.fromEpoch(row.read<int>('first_date')),
          lastDate: PracticeTime.fromEpoch(row.read<int>('last_date')),
          earliestMinute: row.read<int>('earliest_minute'),
          latestMinute: row.read<int>('latest_minute'),
          durationMinutes: row.read<int>('duration_minutes'),
          staffId: row.readNullable<int>('staff_id'),
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('created_at'),
          ),
          state: AppointmentWaitlistState.values.byName(
            row.read<String>('state'),
          ),
          offeredStart: row.readNullable<int>('offered_start') == null
              ? null
              : PracticeTime.fromEpoch(row.read<int>('offered_start')),
          offerExpiresAt: row.readNullable<int>('offer_expires_at') == null
              ? null
              : PracticeTime.fromEpoch(row.read<int>('offer_expires_at')),
        ),
    ];
  }

  Future<int> addAppointmentWaitlistEntry({
    required int patientId,
    required String title,
    required DateTime firstDate,
    required DateTime lastDate,
    required int earliestMinute,
    required int latestMinute,
    required int durationMinutes,
    required int? staffId,
    DateTime? createdAt,
  }) async {
    final first = PracticeTime.midnight(firstDate);
    final last = PracticeTime.midnight(lastDate);
    if (title.trim().isEmpty ||
        title.trim().length > 80 ||
        first.isAfter(last) ||
        !appointmentSchedule.durations.contains(durationMinutes) ||
        earliestMinute < appointmentSchedule.hours.startMinute ||
        latestMinute > appointmentSchedule.hours.endMinute - durationMinutes ||
        earliestMinute > latestMinute ||
        (earliestMinute - appointmentSchedule.hours.startMinute) %
                appointmentSchedule.slotLength.inMinutes !=
            0 ||
        (latestMinute - appointmentSchedule.hours.startMinute) %
                appointmentSchedule.slotLength.inMinutes !=
            0) {
      throw const FormatException('Ungültige Wartelistenanfrage');
    }
    return transaction(() async {
      await customStatement(
        """
        INSERT INTO appointment_waitlist(
          patient_id,title,first_date,last_date,earliest_minute,
          latest_minute,duration_minutes,staff_id,created_at
        ) VALUES (?,?,?,?,?,?,?,?,?)
        """,
        [
          patientId,
          title.trim(),
          first.millisecondsSinceEpoch,
          last.millisecondsSinceEpoch,
          earliestMinute,
          latestMinute,
          durationMinutes,
          staffId,
          (createdAt ?? PracticeTime.now()).millisecondsSinceEpoch,
        ],
      );
      return (await customSelect(
        'SELECT last_insert_rowid() AS id',
      ).getSingle()).read<int>('id');
    });
  }

  Future<bool> refreshAppointmentWaitlist([DateTime? time]) =>
      transaction(() => _expireWaitlistOffers(time ?? PracticeTime.now()));

  Future<bool> confirmAppointmentWaitlistOffer(
    int entryId, [
    DateTime? time,
  ]) => transaction(() async {
    final now = time ?? PracticeTime.now();
    final rows = await customSelect(
      """
      SELECT * FROM appointments
      WHERE waitlist_entry_id=? AND booking_state='offered'
      """,
      variables: [Variable.withInt(entryId)],
    ).get();
    if (rows.isEmpty) return false;
    final offer = _appointmentFromRow(rows.single);
    final expiry = rows.single.readNullable<int>('offer_expires_at');
    if (expiry == null ||
        expiry <= now.millisecondsSinceEpoch ||
        !offer.start.isAfter(now)) {
      await _expireWaitlistOffers(now);
      return false;
    }
    final changed = await customUpdate(
      """
      UPDATE appointments
      SET booking_state='local',
        staff_id=COALESCE((SELECT staff_id FROM appointment_waitlist WHERE id=?),staff_id),
        waitlist_entry_id=NULL,offer_expires_at=NULL
      WHERE id=? AND waitlist_entry_id=? AND booking_state='offered'
        AND offer_expires_at>? AND start>?
      """,
      variables: [
        Variable.withInt(entryId),
        Variable.withInt(offer.id),
        Variable.withInt(entryId),
        Variable.withInt(now.millisecondsSinceEpoch),
        Variable.withInt(now.millisecondsSinceEpoch),
      ],
    );
    if (changed != 1) return false;
    await customUpdate(
      "UPDATE appointment_waitlist SET state='accepted' WHERE id=? AND state='offered'",
      variables: [Variable.withInt(entryId)],
    );
    return true;
  });

  Future<bool> declineAppointmentWaitlistOffer(
    int entryId, [
    DateTime? time,
  ]) => transaction(() async {
    final now = time ?? PracticeTime.now();
    final row = await customSelect(
      """
      SELECT * FROM appointments
      WHERE waitlist_entry_id=? AND booking_state='offered'
      """,
      variables: [Variable.withInt(entryId)],
    ).get();
    if (row.isEmpty) return false;
    final offer = _appointmentFromRow(row.single);
    final expiry = row.single.readNullable<int>('offer_expires_at');
    if (expiry == null ||
        expiry <= now.millisecondsSinceEpoch ||
        !offer.start.isAfter(now)) {
      await _expireWaitlistOffers(now);
      return false;
    }
    await customUpdate(
      "UPDATE appointment_waitlist SET state='declined' WHERE id=? AND state='offered'",
      variables: [Variable.withInt(entryId)],
    );
    await customStatement('DELETE FROM appointments WHERE id=?', [offer.id]);
    if (offer.start.isAfter(now)) await _offerNextWaiter(offer, now);
    return true;
  });

  Future<bool> removeAppointmentWaitlistEntry(
    int entryId, [
    DateTime? time,
  ]) => transaction(() async {
    final now = time ?? PracticeTime.now();
    final changed = await customUpdate(
      "UPDATE appointment_waitlist SET state='cancelled' WHERE id=? AND state='waiting'",
      variables: [Variable.withInt(entryId)],
    );
    if (changed == 1) return true;
    return _releaseWaitlistOffer(entryId, 'cancelled', now);
  });

  Future<void> removePatientFromAppointmentWaitlist(
    int patientId, [
    DateTime? time,
  ]) => transaction(() async {
    final now = time ?? PracticeTime.now();
    final entries = await customSelect(
      "SELECT id FROM appointment_waitlist WHERE patient_id=? AND state IN ('waiting','offered') ORDER BY created_at,id",
      variables: [Variable.withInt(patientId)],
    ).get();
    for (final row in entries) {
      await customUpdate(
        "UPDATE appointment_waitlist SET state='cancelled' WHERE id=?",
        variables: [Variable.withInt(row.read<int>('id'))],
      );
      await _releaseWaitlistOffer(
        row.read<int>('id'),
        'cancelled',
        now,
        updateEntry: false,
      );
    }
  });

  Future<bool> _releaseWaitlistOffer(
    int entryId,
    String state,
    DateTime now, {
    bool updateEntry = true,
  }) async {
    final rows = await customSelect(
      """
      SELECT * FROM appointments
      WHERE waitlist_entry_id=? AND booking_state='offered'
      """,
      variables: [Variable.withInt(entryId)],
    ).get();
    if (rows.isEmpty) return false;
    final offer = _appointmentFromRow(rows.single);
    if (updateEntry) {
      await customUpdate(
        'UPDATE appointment_waitlist SET state=? WHERE id=? AND state=?',
        variables: [
          Variable.withString(state),
          Variable.withInt(entryId),
          Variable.withString('offered'),
        ],
      );
    }
    await customStatement('DELETE FROM appointments WHERE id=?', [offer.id]);
    if (offer.start.isAfter(now)) await _offerNextWaiter(offer, now);
    return true;
  }

  Future<bool> _expireWaitlistOffers(DateTime now) async {
    final rows = await customSelect(
      """
      SELECT * FROM appointments
      WHERE booking_state='offered'
        AND (offer_expires_at<=? OR start<=?)
      ORDER BY start,id
      """,
      variables: [
        Variable.withInt(now.millisecondsSinceEpoch),
        Variable.withInt(now.millisecondsSinceEpoch),
      ],
    ).get();
    for (final row in rows) {
      final offer = _appointmentFromRow(row);
      final entryId = row.read<int>('waitlist_entry_id');
      await customUpdate(
        "UPDATE appointment_waitlist SET state='expired' WHERE id=? AND state='offered'",
        variables: [Variable.withInt(entryId)],
      );
      await customStatement('DELETE FROM appointments WHERE id=?', [offer.id]);
      if (offer.start.isAfter(now)) await _offerNextWaiter(offer, now);
    }
    return rows.isNotEmpty;
  }

  Future<bool> _offerNextWaiter(Appointment released, DateTime now) async {
    if (!released.start.isAfter(now)) return false;
    final day = PracticeTime.midnight(released.start);
    final minute = released.start.hour * 60 + released.start.minute;
    final candidates = await customSelect(
      """
      SELECT * FROM appointment_waitlist
      WHERE state='waiting' AND first_date<=? AND last_date>=?
        AND earliest_minute<=? AND latest_minute>=?
        AND duration_minutes=?
        AND (?=0 OR staff_id IS NULL OR staff_id=?)
      ORDER BY created_at,id
      LIMIT 1
      """,
      variables: [
        Variable.withInt(day.millisecondsSinceEpoch),
        Variable.withInt(day.millisecondsSinceEpoch),
        Variable.withInt(minute),
        Variable.withInt(minute),
        Variable.withInt(released.durationMinutes),
        Variable.withInt(released.staffId == null ? 0 : 1),
        Variable.withInt(released.staffId ?? -1),
      ],
    ).get();
    if (candidates.isEmpty) return false;
    final candidate = candidates.single;
    final entryId = candidate.read<int>('id');
    final changed = await customUpdate(
      "UPDATE appointment_waitlist SET state='offered' WHERE id=? AND state='waiting'",
      variables: [Variable.withInt(entryId)],
    );
    if (changed != 1) return false;
    final expiry = now.add(const Duration(hours: 24));
    final expiresAt = expiry.isBefore(released.start) ? expiry : released.start;
    await customStatement(
      """
      INSERT INTO appointments(
        title,start,patient_id,booking_state,request_id,requested_slot,
        staff_id,duration_minutes,series_id,series_index,series_count,
        waitlist_entry_id,offer_expires_at
      ) VALUES (?,?,?,'offered',NULL,NULL,?,?,NULL,NULL,NULL,?,?)
      ON CONFLICT DO NOTHING
      """,
      [
        candidate.read<String>('title'),
        released.start.millisecondsSinceEpoch,
        candidate.read<int>('patient_id'),
        released.staffId,
        released.durationMinutes,
        entryId,
        expiresAt.millisecondsSinceEpoch,
      ],
    );
    final inserted = (await customSelect(
      'SELECT changes() AS n',
    ).getSingle()).read<int>('n');
    if (inserted == 1) return true;
    await customUpdate(
      "UPDATE appointment_waitlist SET state='waiting' WHERE id=? AND state='offered'",
      variables: [Variable.withInt(entryId)],
    );
    return false;
  }

  Future<List<Appointment>> appointments() async {
    final rows = await customSelect(
      'SELECT * FROM appointments ORDER BY start',
    ).get();
    return [for (final row in rows) _appointmentFromRow(row)];
  }

  Future<List<AppointmentStatusChange>> appointmentStatusHistory(
    int appointmentId,
  ) async {
    final rows = await customSelect(
      'SELECT * FROM appointment_status_history WHERE appointment_id=? ORDER BY changed_at DESC,id DESC',
      variables: [Variable.withInt(appointmentId)],
    ).get();
    return [
      for (final row in rows)
        (
          id: row.read<int>('id'),
          appointmentId: row.read<int>('appointment_id'),
          previous: AppointmentProgress.fromStorage(
            row.read<String>('previous_state'),
          ),
          next: AppointmentProgress.fromStorage(row.read<String>('new_state')),
          actor: row.read<String>('actor'),
          changedAt: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('changed_at'),
          ),
        ),
    ];
  }

  Future<bool> updateAppointmentProgress(
    int appointmentId,
    AppointmentProgress next, {
    required String actor,
    DateTime? changedAt,
  }) async {
    final normalizedActor = actor.trim();
    if (normalizedActor.isEmpty || normalizedActor.length > 80) {
      throw const FormatException('A valid actor is required');
    }

    return transaction(() async {
      final rows = await customSelect(
        'SELECT booking_state,progress_state FROM appointments WHERE id=?',
        variables: [Variable.withInt(appointmentId)],
      ).get();
      if (rows.isEmpty) return false;
      final row = rows.single;
      if (!{'local', 'confirmed'}.contains(row.read<String>('booking_state'))) {
        return false;
      }

      final previous = AppointmentProgress.fromStorage(
        row.read<String>('progress_state'),
      );
      if (previous == next) return false;

      final updated = await customUpdate(
        """
        UPDATE appointments SET progress_state=?
        WHERE id=? AND booking_state IN ('local','confirmed')
          AND progress_state=?
        """,
        variables: [
          Variable.withString(next.storageValue),
          Variable.withInt(appointmentId),
          Variable.withString(previous.storageValue),
        ],
      );
      if (updated != 1) return false;

      await customStatement(
        'INSERT INTO appointment_status_history(appointment_id,previous_state,new_state,actor,changed_at) VALUES (?,?,?,?,?)',
        [
          appointmentId,
          previous.storageValue,
          next.storageValue,
          normalizedActor,
          (changedAt ?? PracticeTime.now()).millisecondsSinceEpoch,
        ],
      );
      return true;
    });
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
    return {
      for (final row in rows)
        slotKey(PracticeTime.fromEpoch(row.read<int>('start'))),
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
    if (sync &&
        (staffId != null ||
            durationMinutes != appointmentSchedule.slotLength.inMinutes)) {
      throw const FormatException(
        'Synchronized reservations must use 30-minute slots',
      );
    }
    return transaction(() async {
      if (!start.isAfter(PracticeTime.now())) return false;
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
    _checkSlot(start, durationMinutes);
    if (!start.isAfter(PracticeTime.now())) return false;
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
            progress: AppointmentProgress.scheduled,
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
    required AppointmentProgress progress,
  }) async {
    await customStatement(
      '''
      INSERT INTO appointments(
        id,title,start,patient_id,booking_state,request_id,requested_slot,
        staff_id,duration_minutes,series_id,series_index,series_count,progress_state
      ) VALUES (?,?,?,?,'local',NULL,NULL,?,?,?,?,?,?)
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
        progress.storageValue,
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
                .where((value) => value.start.isAfter(PracticeTime.now()))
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
          if (!proposedStart.isAfter(PracticeTime.now())) {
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
            progress: target.progress,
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
            progress: update.progress,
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
      final all = await customSelect(
        "SELECT * FROM appointments WHERE series_id=? AND booking_state='local' ORDER BY series_index",
        variables: [Variable.withString(seriesId)],
      ).get();
      final appointments = [for (final row in all) _appointmentFromRow(row)];
      final selected = appointments.where((value) => value.id == item.id);
      if (selected.length != 1 ||
          selected.single.start != item.start ||
          selected.single.seriesIndex != item.seriesIndex) {
        return false;
      }

      final now = PracticeTime.now();
      final targets = switch (scope) {
        AppointmentSeriesScope.single =>
          selected.single.start.isBefore(now) ? [] : [selected.single],
        AppointmentSeriesScope.fromOccurrence =>
          appointments
              .where(
                (value) =>
                    value.seriesIndex! >= item.seriesIndex! &&
                    !value.start.isBefore(now),
              )
              .toList(),
        AppointmentSeriesScope.allFuture =>
          appointments.where((value) => !value.start.isBefore(now)).toList(),
      };
      for (final target in targets) {
        final deleted = await customUpdate(
          "DELETE FROM appointments WHERE id=? AND booking_state='local'",
          variables: [Variable.withInt(target.id)],
        );
        if (deleted == 1) await _offerNextWaiter(target, now);
      }
      return targets.isNotEmpty;
    });
  }

  /// Reuse local title and profile. A rejected request ID is never recycled.
  Future<bool> retryAppointment(Appointment item, DateTime start) async {
    _checkSlot(start, item.durationMinutes);
    if (item.staffId != null ||
        item.durationMinutes != appointmentSchedule.slotLength.inMinutes ||
        !start.isAfter(PracticeTime.now())) {
      return false;
    }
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
  Future<bool> cancelAppointment(int id, [DateTime? time]) =>
      transaction(() async {
        final now = time ?? PracticeTime.now();
        final rows = await customSelect(
          'SELECT * FROM appointments WHERE id=?',
          variables: [Variable.withInt(id)],
        ).get();
        if (rows.isEmpty) return false;
        final item = _appointmentFromRow(rows.single);
        if (item.status == BookingStatus.local) {
          await customStatement('DELETE FROM appointments WHERE id=?', [id]);
          await _offerNextWaiter(item, now);
          return false;
        }
        if (item.status == BookingStatus.offered) {
          return _releaseWaitlistOffer(
            rows.single.read<int>('waitlist_entry_id'),
            'declined',
            now,
          );
        }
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
