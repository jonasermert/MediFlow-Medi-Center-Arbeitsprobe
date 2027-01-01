import 'package:material_ui/material_ui.dart';

import '../../data/assistant/assistant_api.dart';
import 'controller.dart';

class AnswerTurn extends StatelessWidget {
  const AnswerTurn({super.key, required this.turn, required this.retry});
  final Turn turn;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                turn.question,
                style: TextStyle(color: colors.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (turn.busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text('Handbuch wird geprüft …'),
          ] else if (turn.reply case final reply?)
            Semantics(liveRegion: true, child: _Answer(reply))
          else ...[
            const Text('Handbuch derzeit nicht erreichbar.'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Erneut versuchen'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer(this.reply);
  final AssistantReply reply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = switch (reply.mode) {
      AnswerMode.model => 'Lokale KI · Belegte Antwort',
      AnswerMode.search => 'Dokumentensuche · Originalauszug',
      AnswerMode.unavailable => 'KI nicht verfügbar · Originalauszug',
      AnswerMode.none => 'Kein passender Beleg',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        if (reply.mode == AnswerMode.none) ...[
          const SizedBox(height: 8),
          const Text(
            'Dazu habe ich im freigegebenen Handbuch nichts gefunden. Frage zum Beispiel nach der Postabholung oder der Schichtübergabe.',
          ),
        ],
        for (final source in reply.sources) ...[
          const SizedBox(height: 8),
          Text(source.quotes.join(' '), style: theme.textTheme.bodyLarge),
          const SizedBox(height: 10),
          Card.filled(
            child: ExpansionTile(
              title: Text('Quelle · ${source.id}'),
              subtitle: Text('${source.title} · ${source.section}'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${source.site?.label ?? 'Beide Standorte'} · Stand ${source.revision}',
                  style: theme.textTheme.labelMedium,
                ),
                Text('Freigegeben · Version ${source.version}'),
                const SizedBox(height: 8),
                for (final sentence in source.sentences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      sentence,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: source.quotes.contains(sentence)
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
