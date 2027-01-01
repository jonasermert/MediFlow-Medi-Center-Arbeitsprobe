import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/sync/ticket_store.dart';
import 'queue.dart';
import 'sync.dart';

class SyncPanel extends ConsumerWidget {
  const SyncPanel({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(queueSyncProvider);
    final local = status.phase == SyncPhase.local;
    final conflicts = status.conflicts.length;
    final count = status.pending.length - conflicts;
    final last = status.lastSuccess;
    final retry = status.retryIn;
    final (icon, label) = switch (status.phase) {
      SyncPhase.local => (Icons.phone_android, 'Nur auf diesem Gerät'),
      SyncPhase.pending => (Icons.schedule, 'Abgleich ausstehend'),
      SyncPhase.running => (Icons.sync, 'Abgleich läuft …'),
      SyncPhase.online => (
        Icons.cloud_done_outlined,
        conflicts > 0 || count > 0 ? 'Verbunden' : 'Warteliste abgeglichen',
      ),
      SyncPhase.offline => (
        Icons.cloud_off_outlined,
        'Server nicht erreichbar',
      ),
      SyncPhase.storageError => (Icons.error_outline, 'Speicher prüfen'),
    };
    final details = [
      if (conflicts > 0)
        '$conflicts ${conflicts == 1 ? "Konflikt" : "Konflikte"}',
      if (count > 0) '$count ausstehend',
      if (!compact && retry != null) 'Neuer Versuch nach ${retry.inSeconds} s',
      if (!compact && last != null)
        'Letzter Abgleich um ${TimeOfDay.fromDateTime(last).format(context)}',
    ];
    final style = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: style.labelLarge),
                if (details.isNotEmpty)
                  Text(details.join(' · '), style: style.bodySmall),
              ],
            ),
          ),
          if (!compact && !local)
            IconButton(
              tooltip: 'Jetzt abgleichen',
              onPressed: status.busy
                  ? null
                  : ref.read(queueSyncProvider.notifier).run,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
    );
  }
}

class TicketConflict extends ConsumerWidget {
  const TicketConflict(this.row, {super.key});
  final TicketRecord row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final busy = ref.watch(queueSyncProvider.select((s) => s.busy));
    final sync = ref.read(queueSyncProvider.notifier);
    final local = Stage.values.byName(row.local.stage).label;
    final server = Stage.values.byName(row.conflict!.stage).label;
    return Card.filled(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${row.local.code} · Konflikt',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: colors.onErrorContainer),
            ),
            const SizedBox(height: 8),
            Text(
              'Auf diesem Gerät: $local\nAuf dem Server: $server',
              style: TextStyle(color: colors.onErrorContainer),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.tonal(
                  onPressed: busy
                      ? null
                      : () => sync.resolve(row, useServer: true),
                  child: const Text('Server übernehmen'),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => sync.resolve(row, useServer: false),
                  child: const Text('Lokal behalten'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
