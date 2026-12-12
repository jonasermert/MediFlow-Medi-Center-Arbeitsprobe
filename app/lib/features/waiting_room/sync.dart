import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/practice.dart';
import '../../data/session.dart';
import '../../data/ticket_api.dart';
import '../../data/ticket_store.dart';

final ticketApiProvider = Provider<TicketApi?>((ref) {
  final connection = ref.watch(connectionProvider);
  return connection == null ? null : ServerpodTickets(connection);
});

enum SyncPhase { local, pending, running, online, offline, storageError }

class QueueSyncState {
  const QueueSyncState(
    this.phase, {
    this.pending = const [],
    this.revision = 0,
    this.retryIn,
    this.lastSuccess,
  });

  final SyncPhase phase;
  final List<TicketRecord> pending;
  final int revision;
  final Duration? retryIn;
  final DateTime? lastSuccess;

  bool get busy => phase == SyncPhase.running;
  Iterable<TicketRecord> get conflicts =>
      pending.where((r) => r.conflict != null);
  bool blocked(String code) => conflicts.any((r) => r.local.code == code);
}

final queueSyncProvider = NotifierProvider<QueueSync, QueueSyncState>(
  QueueSync.new,
);

/// Exactly one worker per active reception session. A session change cancels
/// the timer and invalidates outstanding callbacks, including HTTP replies.
class QueueSync extends Notifier<QueueSyncState> {
  Timer? _timer;
  int _epoch = 0;
  bool _again = false;
  int _failures = 0;
  late Session _session;
  late Practice _db;
  TicketApi? _api;

  @override
  QueueSyncState build() {
    _session = ref.watch(sessionProvider);
    _api = _session.canEdit ? ref.watch(ticketApiProvider) : null;
    if (_api != null) _db = ref.watch(databaseProvider);
    _failures = 0;
    _again = false;
    ref.onDispose(() {
      _epoch++;
      _timer?.cancel();
    });
    if (_api == null) return const QueueSyncState(SyncPhase.local);
    _schedule(Duration.zero);
    return const QueueSyncState(SyncPhase.pending);
  }

  bool _active(int epoch) =>
      epoch == _epoch &&
      ref.mounted &&
      identical(_session, ref.read(sessionProvider)) &&
      _session.canEdit;

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, run);
  }

  void changed() {
    if (_api == null) return;
    if (state.busy) {
      _again = true;
    } else {
      _publish(SyncPhase.pending);
      _schedule(const Duration(milliseconds: 250));
    }
  }

  void _publish(
    SyncPhase phase, {
    List<TicketRecord>? pending,
    bool refresh = false,
    Duration? retry,
    DateTime? lastSuccess,
  }) {
    state = QueueSyncState(
      phase,
      pending: pending ?? state.pending,
      revision: state.revision + (refresh ? 1 : 0),
      retryIn: retry,
      lastSuccess:
          lastSuccess ??
          (phase == SyncPhase.online ? DateTime.now() : state.lastSuccess),
    );
  }

  Future<void> run() async {
    final api = _api;
    final epoch = _epoch;
    if (api == null || state.busy || !_active(epoch)) return;
    _timer?.cancel();
    _again = false;
    _publish(SyncPhase.running);
    final db = _db;
    final site = _session.site.name;
    var refresh = false;
    var phase = SyncPhase.online;
    var networking = false;
    try {
      final previousSuccess = await db.lastSuccessfulSync('tickets');
      if (!_active(epoch)) return;
      _publish(SyncPhase.running, lastSuccess: previousSuccess);
      final original = await db.ticketRecords();
      if (!_active(epoch)) return;
      _publish(
        SyncPhase.running,
        pending: original.where((t) => t.pending).toList(),
      );
      networking = true;
      final snapshot = await api.fetch(site);
      if (!_active(epoch)) return;
      networking = false;
      refresh = await db.mergeTickets(snapshot);
      if (!_active(epoch)) return;
      final rows = await db.ticketRecords();
      for (final row in rows) {
        if (!_active(epoch)) return;
        if (!row.pending || row.conflict != null) continue;
        networking = true;
        final reply = await api.write(site, row.local);
        if (!_active(epoch)) return;
        networking = false;
        final updated = await db.mergeTickets([reply], sent: row.local);
        refresh = refresh || updated;
      }
      final successAt = DateTime.now();
      await db.recordSuccessfulSync('tickets', successAt);
      if (!_active(epoch)) return;
      _publish(SyncPhase.running, lastSuccess: successAt);
    } catch (_) {
      phase = networking ? SyncPhase.offline : SyncPhase.storageError;
    }
    if (!_active(epoch)) return;
    List<TicketRecord>? pending;
    try {
      pending = (await db.ticketRecords()).where((t) => t.pending).toList();
    } catch (_) {
      phase = SyncPhase.storageError;
    }
    if (!_active(epoch)) return;
    if (phase != SyncPhase.online) {
      const seconds = [2, 4, 8, 16, 32, 60];
      final retry = Duration(seconds: seconds[_failures]);
      if (_failures < seconds.length - 1) _failures++;
      _publish(phase, pending: pending, refresh: refresh, retry: retry);
      _schedule(retry);
      return;
    }
    _failures = 0;
    _publish(phase, pending: pending, refresh: refresh);
    _schedule(_again ? Duration.zero : const Duration(seconds: 20));
  }

  Future<void> resolve(TicketRecord row, {required bool useServer}) async {
    final epoch = _epoch;
    if (_api == null ||
        state.busy ||
        !_active(epoch) ||
        !state.conflicts.contains(row)) {
      return;
    }
    _timer?.cancel();
    _publish(SyncPhase.running);
    try {
      final changed = await _db.resolveTicket(row, useServer: useServer);
      if (!_active(epoch)) return;
      _publish(
        SyncPhase.pending,
        refresh: changed,
        pending: state.pending.where((r) => r != row).toList(),
      );
      await run();
    } catch (_) {
      if (!_active(epoch)) return;
      const retry = Duration(seconds: 2);
      _publish(SyncPhase.storageError, retry: retry);
      _schedule(retry);
    }
  }
}
