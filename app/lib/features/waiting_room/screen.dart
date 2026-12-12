import '../../data/session.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'queue.dart';

class WaitingRoom extends ConsumerWidget {
  const WaitingRoom({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(queueProvider);
    if (result.hasError) {
      return Center(
        child: FilledButton(
          onPressed: () => ref.invalidate(queueProvider),
          child: const Text('Erneut laden'),
        ),
      );
    }
    if (!result.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final tickets = result.requireValue;
    final session = ref.watch(sessionProvider);
    final controller = ref.read(queueProvider.notifier);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('MediFlow'),
        actions: [
          IconButton(
            tooltip: 'Rückgängig',
            onPressed: session.canEdit && controller.canUndo
                ? controller.undo
                : null,
            icon: const Icon(Icons.undo),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Wartezimmer', style: theme.textTheme.headlineMedium),
                Text('${session.site.label} · Demodaten'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final stage in Stage.values)
                      Chip(
                        label: Text(
                          '${stage.label} · ${tickets.values.where((s) => s == stage).length}',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final entry in tickets.entries)
                  Card.filled(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                style: theme.textTheme.titleLarge,
                              ),
                              Text(entry.value.label),
                            ],
                          ),
                          if (session.canEdit)
                            if (entry.value.action case final String action)
                              FilledButton.tonal(
                                key: ValueKey(entry.key),
                                onPressed: () => controller.advance(entry.key),
                                child: Text(action),
                              ),
                        ],
                      ),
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
