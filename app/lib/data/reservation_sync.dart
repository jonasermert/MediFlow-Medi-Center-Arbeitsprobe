import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'practice.dart';
import 'reservation_api.dart';
import 'reservation_store.dart';
import 'session.dart';

final reservationApiProvider = Provider<ReservationApi?>((ref) {
  final connection = ref.watch(connectionProvider);
  return connection == null ? null : ServerpodReservations(connection);
});

typedef ReservationSyncState = ({int revision, bool busy, int? retrySeconds});
final reservationSyncProvider =
    NotifierProvider<ReservationSync, ReservationSyncState>(
      ReservationSync.new,
    );

/// Each request is already durable when the worker is notified. A desk may
/// switch sites while offline. Only process files granted to this session.
class ReservationSync extends Notifier<ReservationSyncState> {
  Timer? _timer;
  int _epoch = 0;
  bool _again = false;
  int _failures = 0;
  ReservationApi? _api;

  @override
  ReservationSyncState build() {
    final editing = ref.watch(sessionProvider.select((s) => s.canEdit));
    _api = editing ? ref.watch(reservationApiProvider) : null;
    _failures = 0;
    _again = false;
    ref.onDispose(() {
      _epoch++;
      _timer?.cancel();
    });
    if (_api != null) _schedule(Duration.zero);
    return (revision: 0, busy: false, retrySeconds: null);
  }

  bool _active(int epoch) =>
      epoch == _epoch && ref.mounted && ref.read(sessionProvider).canEdit;

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, run);
  }

  void changed() {
    if (_api == null) return;
    state = (
      revision: state.revision + 1,
      busy: state.busy,
      retrySeconds: state.retrySeconds,
    );
    if (state.busy) {
      _again = true;
    } else {
      _schedule(Duration.zero);
    }
  }

  Future<void> run() async {
    final epoch = _epoch;
    final api = _api;
    if (api == null || state.busy || !_active(epoch)) return;
    _timer?.cancel();
    _again = false;
    state = (revision: state.revision, busy: true, retrySeconds: null);
    var revision = state.revision;
    try {
      final databases = ref.read(databasesProvider);
      for (final entry in databases.entries) {
        if (!_active(epoch)) return;
        if (!ref.read(sessionProvider).sites.contains(entry.key)) continue;
        final requests = await entry.value.reservationRequests(entry.key);
        for (final request in requests) {
          if (!_active(epoch)) return;
          final reply = await api.submit(request);
          if (!_active(epoch)) return;
          await entry.value.applyReservation(request, reply);
          revision++;
        }
      }
    } catch (_) {
      if (!_active(epoch)) return;
      const delays = [2, 4, 8, 16, 32, 60];
      final retry = delays[_failures];
      if (_failures < delays.length - 1) _failures++;
      if (state.revision > revision) revision = state.revision;
      state = (revision: revision, busy: false, retrySeconds: retry);
      _schedule(Duration(seconds: retry));
      return;
    }
    if (!_active(epoch)) return;
    _failures = 0;
    if (state.revision > revision) revision = state.revision;
    state = (revision: revision, busy: false, retrySeconds: null);
    if (_again) _schedule(Duration.zero);
  }
}

List<DateTime> daySlots(DateTime day) => [
  for (int i = 0; i < 20; i++)
    DateTime(day.year, day.month, day.day, 8 + i ~/ 2, i.isEven ? 0 : 30),
];

enum AvailabilitySource { local, server, offline }

typedef DayAvailability = ({
  Map<Site, Set<String>> occupied,
  AvailabilitySource source,
});

final dayAvailabilityProvider = FutureProvider.autoDispose
    .family<DayAvailability, DateTime>((ref, day) async {
      if (!ref.watch(sessionProvider.select((s) => s.canEdit))) {
        throw StateError('Nur Lesezugriff');
      }
      ref.watch(reservationSyncProvider.select((s) => s.revision));
      final api = ref.watch(reservationApiProvider);
      final allowed = ref.watch(sessionProvider.select((s) => s.sites));
      final files = ref.watch(databasesProvider);
      final occupied = <Site, Set<String>>{
        for (final entry in files.entries)
          if (allowed.contains(entry.key))
            entry.key: await entry.value.occupiedSlots(day),
      };
      if (api == null) {
        return (occupied: occupied, source: AvailabilitySource.local);
      }
      if (!ref.mounted) throw StateError('Standortansicht geschlossen');
      final timer = Timer(const Duration(seconds: 30), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      try {
        final remote = await api.occupied(day);
        for (final entry in occupied.entries) {
          entry.value.addAll(remote[entry.key.name]!);
        }
        return (occupied: occupied, source: AvailabilitySource.server);
      } catch (_) {
        return (occupied: occupied, source: AvailabilitySource.offline);
      }
    });
