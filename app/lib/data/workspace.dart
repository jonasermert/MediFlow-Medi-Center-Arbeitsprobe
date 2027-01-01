import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'practice.dart';
import 'appointments/reservation_store.dart';
import 'appointments/reservation_sync.dart';
import 'auth/session.dart';
export 'auth/session.dart';
export 'appointments/reservation_store.dart'
    show
        Appointment,
        AppointmentProgress,
        AppointmentSeriesScope,
        AppointmentStatusChange,
        AppointmentWaitlistEntry,
        AppointmentWaitlistState,
        BookingStatus;

typedef PracticeTask = ({int id, String title, bool done, int? staffId});
typedef StaffMember = ({int id, String name});

final staffProvider = FutureProvider<List<StaffMember>>((ref) async {
  return ref.watch(databaseProvider).staffMembers();
});

final appointmentsProvider = FutureProvider<List<Appointment>>((ref) {
  ref.watch(reservationSyncProvider.select((s) => s.revision));
  return ref.watch(databaseProvider).appointments();
});

final appointmentStatusHistoryProvider =
    FutureProvider.family<List<AppointmentStatusChange>, int>((ref, id) {
      if (ref.watch(reservationApiProvider) != null) return const [];
      return ref.watch(databaseProvider).appointmentStatusHistory(id);
    });

final appointmentWaitlistProvider =
    FutureProvider<List<AppointmentWaitlistEntry>>((ref) async {
      if (!ref.watch(sessionProvider.select((session) => session.canEdit)) ||
          ref.watch(reservationApiProvider) != null) {
        return const [];
      }
      final workspace = ref.read(workspaceProvider);
      final changed = await workspace._db.refreshAppointmentWaitlist();
      if (changed) workspace._refreshBookings();
      return workspace._db.activeWaitlistEntries();
    });

final tasksProvider = FutureProvider<List<PracticeTask>>((ref) async {
  final rows = await ref
      .watch(databaseProvider)
      .customSelect('SELECT * FROM tasks ORDER BY done, id DESC')
      .get();
  return [
    for (final row in rows)
      (
        id: row.read<int>('id'),
        title: row.read<String>('title'),
        staffId: row.readNullable<int>("staff_id"),
        done: row.read<int>('done') != 0,
      ),
  ];
});

final workspaceProvider = Provider(Workspace.new);

class Workspace {
  Workspace(this.ref);
  Future<void> addStaff(String name) async {
    await _db.customStatement('INSERT INTO staff(name) VALUES (?)', [
      _title(name),
    ]);
    ref.invalidate(staffProvider);
  }

  Future<void> renameStaff(int id, String name) async {
    await _db.customStatement('UPDATE staff SET name=? WHERE id=?', [
      _title(name),
      id,
    ]);
    ref.invalidate(staffProvider);
  }

  Future<void> removeStaff(int id) async {
    await _db.customStatement('DELETE FROM staff WHERE id=?', [id]);
    ref.invalidate(staffProvider);
    ref.invalidate(tasksProvider);
    ref.invalidate(appointmentsProvider);
    ref.invalidate(appointmentWaitlistProvider);
    ref.invalidate(dayAvailabilityProvider);
  }

  Future<void> assign(int taskId, int? staffId) async {
    await _db.customStatement('UPDATE tasks SET staff_id=? WHERE id=?', [
      staffId,
      taskId,
    ]);
    ref.invalidate(tasksProvider);
  }

  final Ref ref;

  Practice get _db {
    if (!ref.read(sessionProvider).canEdit) throw StateError('Nur Lesezugriff');
    return ref.read(databaseProvider);
  }

  String _title(String value) {
    if (value.trim().isEmpty) throw const FormatException();
    return value.trim();
  }

  void _refreshBookings({bool refreshWaitlist = false}) {
    if (!ref.mounted) return;
    ref.invalidate(appointmentsProvider);
    ref.invalidate(dayAvailabilityProvider);
    if (refreshWaitlist) ref.invalidate(appointmentWaitlistProvider);
    ref.read(reservationSyncProvider.notifier).changed();
  }

  void _ensureLocalWaitlist() {
    if (ref.read(reservationApiProvider) != null) {
      throw const FormatException(
        'Die Termin-Warteliste ist nur in der lokalen Demo verfügbar',
      );
    }
  }

  void _ensureLocalAppointmentProgress() {
    if (ref.read(reservationApiProvider) != null) {
      throw const FormatException(
        'Der Terminstatus-Verlauf ist nur in der lokalen Demo verfügbar',
      );
    }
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
  }) async {
    _ensureLocalWaitlist();
    final id = await _db.addAppointmentWaitlistEntry(
      patientId: patientId,
      title: _title(title),
      firstDate: firstDate,
      lastDate: lastDate,
      earliestMinute: earliestMinute,
      latestMinute: latestMinute,
      durationMinutes: durationMinutes,
      staffId: staffId,
    );
    ref.invalidate(appointmentWaitlistProvider);
    return id;
  }

  Future<bool> confirmAppointmentWaitlistOffer(int entryId) async {
    _ensureLocalWaitlist();
    final saved = await _db.confirmAppointmentWaitlistOffer(entryId);
    if (saved) _refreshBookings(refreshWaitlist: true);
    return saved;
  }

  Future<bool> declineAppointmentWaitlistOffer(int entryId) async {
    _ensureLocalWaitlist();
    final saved = await _db.declineAppointmentWaitlistOffer(entryId);
    if (saved) _refreshBookings(refreshWaitlist: true);
    return saved;
  }

  Future<bool> removeAppointmentWaitlistEntry(int entryId) async {
    _ensureLocalWaitlist();
    final removed = await _db.removeAppointmentWaitlistEntry(entryId);
    if (removed) _refreshBookings(refreshWaitlist: true);
    return removed;
  }

  Future<void> removePatientFromAppointmentWaitlist(int patientId) async {
    if (ref.read(reservationApiProvider) != null) return;
    await _db.removePatientFromAppointmentWaitlist(patientId);
    _refreshBookings(refreshWaitlist: true);
  }

  Future<bool> book(
    String title,
    DateTime start, {
    int? patientId,
    int? staffId,
    int durationMinutes = 30,
    int seriesCount = 1,
  }) async {
    final db = _db;
    final sync = ref.read(reservationApiProvider) != null;
    if (seriesCount < 1 || seriesCount > 12 || (sync && seriesCount > 1)) {
      throw const FormatException('Terminserien sind nur lokal verfügbar');
    }
    final saved = seriesCount == 1
        ? await db.createAppointment(
            _title(title),
            start,
            patientId: patientId,
            staffId: staffId,
            sync: sync,
            durationMinutes: durationMinutes,
          )
        : await db.createAppointmentSeries(
            _title(title),
            start,
            count: seriesCount,
            patientId: patientId,
            staffId: staffId,
            durationMinutes: durationMinutes,
          );
    if (saved) _refreshBookings();
    return saved;
  }

  Future<bool> updateAppointment(
    Appointment item, {
    required String title,
    required DateTime start,
    required int? patientId,
    required int? staffId,
    required int durationMinutes,
    required AppointmentSeriesScope scope,
  }) async {
    if (ref.read(reservationApiProvider) != null) return false;
    final saved = await _db.updateLocalAppointment(
      item,
      title: _title(title),
      start: start,
      patientId: patientId,
      staffId: staffId,
      durationMinutes: durationMinutes,
      scope: scope,
    );
    if (saved) _refreshBookings();
    return saved;
  }

  Future<bool> updateAppointmentProgress(
    int appointmentId,
    AppointmentProgress progress,
  ) async {
    _ensureLocalAppointmentProgress();
    final actor = ref.read(sessionProvider).role?.label;
    if (actor == null) throw StateError('Keine aktive Demo-Rolle');
    final saved = await _db.updateAppointmentProgress(
      appointmentId,
      progress,
      actor: actor,
    );
    if (saved) {
      _refreshBookings();
      ref.invalidate(appointmentStatusHistoryProvider(appointmentId));
    }
    return saved;
  }

  Future<bool> cancelAppointmentSeries(
    Appointment item,
    AppointmentSeriesScope scope,
  ) async {
    if (ref.read(reservationApiProvider) != null) return false;
    final removed = await _db.cancelAppointmentSeries(item, scope);
    if (removed) _refreshBookings(refreshWaitlist: true);
    return removed;
  }

  Future<bool> retryBooking(Appointment item, DateTime start) async {
    if (ref.read(reservationApiProvider) == null) return false;
    final saved = await _db.retryAppointment(item, start);
    if (saved) _refreshBookings();
    return saved;
  }

  Future<bool> cancel(int id) async {
    final queued = await _db.cancelAppointment(id);
    _refreshBookings(refreshWaitlist: true);
    return queued;
  }

  Future<void> addTask(String title) async {
    await _db.customStatement('INSERT INTO tasks(title) VALUES (?)', [
      _title(title),
    ]);
    ref.invalidate(tasksProvider);
  }

  Future<void> toggle(int id, bool done) async {
    await _db.customStatement('UPDATE tasks SET done=? WHERE id=?', [
      done ? 1 : 0,
      id,
    ]);
    ref.invalidate(tasksProvider);
  }

  Future<void> deleteTask(int id) async {
    await _db.customStatement('DELETE FROM tasks WHERE id=?', [id]);
    ref.invalidate(tasksProvider);
  }
}
