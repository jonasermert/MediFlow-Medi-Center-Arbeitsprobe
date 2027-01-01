import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';
import '../sync/system_status.dart';

typedef GuestCounts = ({int waiting, int called, int completed});

final guestSummaryProvider = FutureProvider.autoDispose<GuestCounts>((
  ref,
) async {
  final session = ref.watch(sessionProvider);
  if (!session.summaryOnly || session.expired) {
    throw StateError('Kein Gastzugang');
  }
  final (_, body) = await session.grant!.connection.request(
    path: '/api/summary',
  );
  if (body['sites'] case [
    {
      'site': String site,
      'waiting': int waiting,
      'called': int called,
      'completed': int completed,
    },
  ] when site == session.site.name) {
    return (waiting: waiting, called: called, completed: completed);
  }
  throw const FormatException('Ungültige Übersicht');
});

/// Guest sessions never mount the practice router or read local patient records.
class GuestSummary extends ConsumerWidget {
  const GuestSummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final counts = ref.watch(guestSummaryProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('MediFlow'),
        actions: [
          IconButton(
            tooltip: 'Abmelden',
            onPressed: ref.read(sessionProvider.notifier).logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${session.site.label}  ·  Gast',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Text('Wartezimmer', style: theme.textTheme.headlineLarge),
                const SizedBox(height: 20),
                counts.when(
                  skipLoadingOnRefresh: false,
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) =>
                      const Text('Zahlen derzeit nicht verfügbar.'),
                  data: (data) => Card(
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.schedule, size: 32),
                          const SizedBox(height: 16),
                          Text(
                            '${data.waiting} wartend',
                            style: theme.textTheme.headlineMedium,
                          ),
                          Text(
                            '${data.called} aufgerufen  ·  ${data.completed} erledigt',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: counts.isLoading
                      ? null
                      : () => ref.invalidate(guestSummaryProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Zahlen aktualisieren'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Der Gastzugang zeigt ausschließlich die Anzahl der Tickets an diesem Standort.',
                ),
                const StatusFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
