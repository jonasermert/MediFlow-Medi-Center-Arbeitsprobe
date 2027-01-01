import 'package:drift/drift.dart';
import '../../domain/booking_schedule.dart';
import '../practice.dart';
import '../appointments/reservation_store.dart';

enum VisitArea {
  main('Wartebereich 1'),
  side('Wartebereich 2');

  const VisitArea(this.label);
  final String label;
}

enum VisitStage {
  waiting('Wartet'),
  called('Aufgerufen'),
  treating('In Behandlung'),
  done('Abgeschlossen'),
  voided('Zurückgenommen'),
  absent('Nicht erschienen');

  const VisitStage(this.label);
  final String label;
  bool get active => this == waiting || this == called || this == treating;
  AppointmentProgress get progress => switch (this) {
    waiting || called => AppointmentProgress.arrived,
    treating => AppointmentProgress.inProgress,
    done => AppointmentProgress.completed,
    _ => AppointmentProgress.scheduled,
  };
}

class Visit {
  Visit.fromRow(QueryRow row)
    : id = row.read('id'),
      appointment = row.readNullable<int>('appointment_id'),
      arrived = PracticeTime.fromEpoch(row.read('arrived')),
      area = VisitArea.values.byName(row.read('area')),
      stage = VisitStage.values.byName(row.read('stage')),
      version = row.read('version'),
      revision = row.read('revision'),
      priority = row.read<int>('priority') == 1,
      calls = row.read('calls'),
      conflict = row.read<int>('dirty') == 2,
      dirty = row.read<int>('dirty') == 1;
  final String id;
  final int? appointment;
  final DateTime arrived;
  final VisitArea area;
  final VisitStage stage;
  final int version, revision, calls;
  final bool priority, dirty, conflict;
  int minutesAt(DateTime now) =>
      now.difference(arrived).inMinutes.clamp(0, 1000000000);
  String get code => 'W-${id.substring(0, 6).toUpperCase()}';
}

List<Appointment> todaysBookings(
  List<Appointment> bookings,
  int patient,
  DateTime now,
) => bookings
    .where(
      (b) =>
          b.patientId == patient &&
          b.status.scheduled &&
          b.progress == AppointmentProgress.scheduled &&
          dayKey(b.start) == dayKey(now),
    )
    .toList();

int? averageWait(Iterable<Visit> items, DateTime now) {
  final waiting = items.where((v) => v.stage == VisitStage.waiting);
  if (waiting.isEmpty) return null;
  return (waiting.fold<int>(0, (sum, v) => sum + v.minutesAt(now)) /
          waiting.length)
      .round();
}

extension VisitStore on Practice {
  Future<void> organize(Visit visit, {VisitArea? area, bool? priority}) async {
    final count = await customUpdate(
      """
 UPDATE visits SET area=?,priority=?,version=version+1,dirty=1
 WHERE id=? AND version=? AND stage IN ('waiting','called') AND dirty<>2
 """,
      variables: [
        Variable.withString((area ?? visit.area).name),
        Variable.withInt((priority ?? visit.priority) ? 1 : 0),
        Variable.withString(visit.id),
        Variable.withInt(visit.version),
      ],
    );
    if (count != 1) {
      throw const FormatException('Besuch wurde bereits geändert.');
    }
  }

  Future<List<Visit>> activeVisits() async => (await customSelect("""
 SELECT * FROM visits WHERE stage IN ('waiting','called','treating')
 ORDER BY priority DESC,arrived,id
 """).get()).map(Visit.fromRow).toList();

  Future<void> checkIn(
    int patient,
    int? appointment,
    VisitArea area,
    String actor,
  ) => transaction(() async {
    final now = PracticeTime.now();
    final available = await customSelect(
      """
 SELECT id FROM patients WHERE id=? AND NOT EXISTS (
 SELECT 1 FROM visits WHERE patient_id=patients.id AND stage IN ('waiting','called','treating'))
 """,
      variables: [Variable.withInt(patient)],
    ).get();
    if (available.isEmpty) {
      throw const FormatException('Profil fehlt oder ist bereits eingecheckt.');
    }
    if (appointment != null) {
      final matching = todaysBookings(await appointments(), patient, now);
      if (!matching.any((b) => b.id == appointment) ||
          !await updateAppointmentProgress(
            appointment,
            AppointmentProgress.arrived,
            actor: actor,
            changedAt: now,
          )) {
        throw const FormatException('Termin ist nicht mehr verfügbar.');
      }
    }
    await customStatement(
      'INSERT INTO visits(patient_id,appointment_id,area,arrived) VALUES(?,?,?,?)',
      [patient, appointment, area.name, now.millisecondsSinceEpoch],
    );
  });

  Future<void> advanceVisit(Visit visit, VisitStage next, String actor) =>
      transaction(() async {
        final valid = switch (visit.stage) {
          VisitStage.waiting =>
            next == VisitStage.called || next == VisitStage.voided,
          VisitStage.called =>
            next == VisitStage.treating ||
                next == VisitStage.called ||
                next == VisitStage.absent,
          VisitStage.treating => next == VisitStage.done,
          _ => false,
        };
        if (!valid) throw const FormatException('Ungültiger Statuswechsel.');
        final rows = await customUpdate(
          """
 UPDATE visits SET stage=?,version=version+1,dirty=1,calls=calls+?
 WHERE id=? AND version=? AND stage=? AND dirty<>2
 """,
          variables: [
            Variable.withString(next.name),
            Variable.withInt(next == VisitStage.called ? 1 : 0),
            Variable.withString(visit.id),
            Variable.withInt(visit.version),
            Variable.withString(visit.stage.name),
          ],
        );
        if (rows != 1) {
          throw const FormatException('Eintrag wurde bereits geändert.');
        }
        if (visit.appointment case final id?) {
          await updateAppointmentProgress(id, next.progress, actor: actor);
        }
      });
}
