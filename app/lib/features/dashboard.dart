import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/practice.dart';
import 'waiting_room/queue.dart';

class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(queueProvider);
    final patients = ref.watch(patientsProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('MediFlow')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'PRAXIS NÜRNBERG  /  DEMO',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Text('Praxisübersicht', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 24),
              Card(
                color: colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.schedule, size: 32),
                      const SizedBox(height: 16),
                      queue.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) =>
                            const Text('Warteliste nicht verfügbar'),
                        data: (items) {
                          int count(Stage stage) =>
                              items.values.where((s) => s == stage).length;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${count(Stage.waiting)} wartend',
                                style: theme.textTheme.headlineMedium,
                              ),
                              Text(
                                '${count(Stage.called)} aufgerufen  ·  ${count(Stage.done)} erledigt',
                              ),
                              const SizedBox(height: 16),
                              LinearProgressIndicator(
                                value: items.isEmpty
                                    ? 0
                                    : count(Stage.done) / items.length,
                                semanticsLabel: 'Erledigte Tickets',
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => context.go('/queue'),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Zur Warteliste'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card.filled(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Patientenkartei'),
                  subtitle: Text(
                    patients.hasError
                        ? 'Nicht verfügbar'
                        : '${patients.asData?.value.length ?? '…'} Demoprofile',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/patients'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
