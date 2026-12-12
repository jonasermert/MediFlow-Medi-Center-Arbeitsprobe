import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Stage {
  waiting('Wartet', 'Aufrufen'),
  called('Aufgerufen', 'Abschließen'),
  done('Erledigt', null);

  const Stage(this.label, this.action);
  final String label;
  final String? action;
}

typedef Tickets = Map<String, Stage>;

final queueProvider = NotifierProvider<QueueController, Tickets>(
  QueueController.new,
);

class QueueController extends Notifier<Tickets> {
  Tickets? _previous;

  @override
  Tickets build() => const {
    'A12': Stage.waiting,
    'A13': Stage.waiting,
    'B04': Stage.called,
  };

  bool get canUndo => _previous != null;

  void advance(String id) {
    final current = state[id];
    if (current == null || current == Stage.done) return;
    _previous = state;
    state = Map.unmodifiable({
      ...state,
      id: current == Stage.waiting ? Stage.called : Stage.done,
    });
  }

  void undo() {
    final previous = _previous;
    if (previous == null) return;
    _previous = null;
    state = previous;
  }
}
