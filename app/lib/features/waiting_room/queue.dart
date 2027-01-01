import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/practice.dart';
import '../../data/auth/session.dart';
import 'sync.dart';

enum Stage {
  waiting('Wartet', 'Aufrufen'),
  called('Aufgerufen', 'Abschließen'),
  done('Erledigt', null);

  const Stage(this.label, this.action);
  final String label;
  final String? action;
}

typedef Tickets = Map<String, Stage>;

final queueProvider = AsyncNotifierProvider<QueueController, Tickets>(
  QueueController.new,
);

class QueueController extends AsyncNotifier<Tickets> {
  (String, Stage)? _previous;
  bool _busy = false;
  int _generation = 0;

  @override
  Future<Tickets> build() async {
    _generation++;
    ref.watch(sessionProvider);
    ref.watch(queueSyncProvider.select((s) => s.revision));
    _previous = null;
    final rows = await ref.watch(databaseProvider).tickets();
    return Map.unmodifiable(
      rows.map((k, v) => MapEntry(k, Stage.values.byName(v))),
    );
  }

  bool get canUndo => _previous != null;

  Future<void> advance(String id) async {
    final current = state.asData?.value[id];
    if (current == null || current == Stage.done) return;
    await _write(id, current == Stage.waiting ? Stage.called : Stage.done, (
      id,
      current,
    ));
  }

  Future<void> undo() async {
    final previous = _previous;
    if (previous != null) await _write(previous.$1, previous.$2, null);
  }

  Future<void> _write(String id, Stage next, (String, Stage)? history) async {
    final session = ref.read(sessionProvider);
    final current = state.asData?.value[id];
    final sync = ref.read(queueSyncProvider);
    if (_busy || current == null || !session.canEdit || sync.blocked(id)) {
      return;
    }
    final generation = _generation;
    _busy = true;
    try {
      final saved = await ref
          .read(databaseProvider)
          .setStage(
            id,
            next.name,
            expected: current.name,
            protectConflict: sync.phase != SyncPhase.local,
          );
      if (!ref.mounted || session != ref.read(sessionProvider)) return;
      if (saved) ref.read(queueSyncProvider.notifier).changed();
      if (!saved || generation != _generation) {
        ref.invalidateSelf();
        return;
      }
      _previous = history;
      state = AsyncData(Map.unmodifiable({...state.requireValue, id: next}));
    } catch (error, stack) {
      if (ref.mounted && generation == _generation) {
        state = AsyncError(error, stack);
      }
    } finally {
      _busy = false;
    }
  }
}
