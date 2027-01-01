import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/assistant/assistant_api.dart';
import '../../data/auth/session.dart';

typedef Turn = ({String question, bool busy, AssistantReply? reply});

final assistantProvider =
    NotifierProvider.autoDispose<AssistantController, List<Turn>>(
      AssistantController.new,
    );

/// This history is for display only. Each request sends a single question.
class AssistantController extends Notifier<List<Turn>> {
  int _generation = 0;

  @override
  List<Turn> build() {
    ref.watch(sessionProvider);
    ref.onDispose(() => _generation++);
    return const [];
  }

  void clear() {
    _generation++;
    state = const [];
  }

  Future<void> ask(String text) async {
    final session = ref.read(sessionProvider);
    final question = text.trim();
    if (!session.canAsk ||
        question.isEmpty ||
        question.length > 240 ||
        state.lastOrNull?.busy == true) {
      return;
    }
    final run = ++_generation;
    final api = ref.read(assistantApiProvider);
    final history = state.where((t) => t.reply != null).toList();
    if (history.length >= 6) history.removeAt(0);
    state = [...history, (question: question, busy: true, reply: null)];
    AssistantReply? reply;
    try {
      reply = await api(session.site, question);
    } catch (_) {
      // Show a retry in the current view without echoing transport details.
    }
    if (!ref.mounted ||
        run != _generation ||
        !session.canAsk ||
        !identical(session, ref.read(sessionProvider))) {
      return;
    }
    state = [...history, (question: question, busy: false, reply: reply)];
  }
}
