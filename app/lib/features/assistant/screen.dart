import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';
import 'answer.dart';
import 'controller.dart';

class AssistantScreen extends ConsumerWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.canAsk) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text('Für das Handbuch ist ein Praxiskonto erforderlich.'),
        ),
      );
    }
    return _Conversation(key: ObjectKey(session), session: session);
  }
}

class _Conversation extends ConsumerStatefulWidget {
  const _Conversation({super.key, required this.session});
  final Session session;

  @override
  ConsumerState<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends ConsumerState<_Conversation> {
  final _question = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _question.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String text) {
    if (text.trim().isEmpty || text.length > 240) return;
    FocusScope.of(context).unfocus();
    _question.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    ref.read(assistantProvider.notifier).ask(text);
  }

  @override
  Widget build(BuildContext context) {
    final turns = ref.watch(assistantProvider);
    final busy = turns.lastOrNull?.busy == true;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Praxisassistent'),
        actions: [
          if (turns.isNotEmpty)
            IconButton(
              tooltip: 'Verlauf löschen',
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                _question.clear();
                ref.read(assistantProvider.notifier).clear();
              },
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Text(
                    '${widget.session.site.label}  ·  Fiktives Handbuch',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: turns.isEmpty
                      ? _Welcome(
                          manager: widget.session.role == Role.manager,
                          ask: _ask,
                        )
                      : ListView.builder(
                          controller: _scroll,
                          reverse: true,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: turns.length,
                          itemBuilder: (_, index) {
                            final turn = turns[turns.length - index - 1];
                            return AnswerTurn(
                              key: ObjectKey(turn.reply ?? turn.question),
                              turn: turn,
                              retry: () => _ask(turn.question),
                            );
                          },
                        ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _question,
                              enabled: !busy,
                              minLines: 1,
                              maxLines: 3,
                              maxLength: 240,
                              textInputAction: TextInputAction.send,
                              onSubmitted: _ask,
                              decoration: const InputDecoration(
                                labelText: 'Frage zum Ablauf',
                                counterText: '',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _question,
                            builder: (_, input, _) => IconButton.filled(
                              tooltip: 'Frage senden',
                              icon: const Icon(Icons.arrow_upward),
                              onPressed:
                                  busy ||
                                      input.text.trim().isEmpty ||
                                      input.text.length > 240
                                  ? null
                                  : () => _ask(input.text),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Nur Demodaten eingeben. Keine medizinische Beratung.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.manager, required this.ask});
  final bool manager;
  final ValueChanged<String> ask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CircleAvatar(
            radius: 26,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.menu_book_outlined,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Was möchtest du nachschlagen?',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Jede Frage wird einzeln im Handbuch deines Standorts gesucht. Unter der Antwort kannst du die Quelle öffnen.',
        ),
        const SizedBox(height: 24),
        for (final question in [
          'Wann wird die Post abgeholt?',
          'Wo ist der Besprechungsraum?',
          'Was gehört zur Schichtübergabe?',
          if (manager) 'Wer prüft den Monatsbericht?',
        ])
          Card.filled(
            child: ListTile(
              title: Text(question),
              trailing: const Icon(Icons.arrow_forward, size: 20),
              onTap: () => ask(question),
            ),
          ),
      ],
    );
  }
}
