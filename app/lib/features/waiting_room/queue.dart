import '../../data/session.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/practice.dart';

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

  @override
  Future<Tickets> build() async {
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
    if (_busy || !ref.read(sessionProvider).canEdit) return;
    _busy = true;
    try {
      await ref.read(databaseProvider).setStage(id, next.name);
      _previous = history;
      state = AsyncData(Map.unmodifiable({...state.requireValue, id: next}));
    } catch (error, stack) {
      state = AsyncError(error, stack);
    } finally {
      _busy = false;
    }
  }
}
