import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/practice.dart';
import '../../data/appointments/reservation_store.dart';
import '../../data/appointments/reservation_sync.dart';
import '../../data/auth/session.dart';
import '../../data/workspace.dart';
import '../waiting_room/sync.dart';

typedef PendingReservationSummary = ({
  int requests,
  int cancellations,
  DateTime? lastSuccess,
});

final pendingReservationSummaryProvider =
    FutureProvider.autoDispose<PendingReservationSummary>((ref) async {
      final session = ref.watch(sessionProvider);
      ref.watch(reservationSyncProvider.select((state) => state.revision));
      final databases = ref.watch(databasesProvider);
      if (!session.canEdit) {
        return (requests: 0, cancellations: 0, lastSuccess: null);
      }

      var requests = 0;
      var cancellations = 0;
      DateTime? lastSuccess;
      for (final site in session.sites) {
        final database = databases[site]!;
        final pending = await database.reservationRequests(site);
        requests += pending.length;
        cancellations += pending.where((request) => request.cancel).length;
        final siteLastSuccess = await database.lastSuccessfulSync(
          'reservations',
        );
        if (siteLastSuccess != null &&
            (lastSuccess == null || siteLastSuccess.isAfter(lastSuccess))) {
          lastSuccess = siteLastSuccess;
        }
      }
      return (
        requests: requests,
        cancellations: cancellations,
        lastSuccess: lastSuccess,
      );
    });

class SyncOverviewScreen extends ConsumerWidget {
  const SyncOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final editable = ref.watch(
      sessionProvider.select((session) => session.canEdit),
    );
    if (!editable) {
      return Scaffold(
        appBar: AppBar(title: const Text('Synchronisierung')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Für diese Übersicht ist ein Mitarbeitendenzugang nötig.',
            ),
          ),
        ),
      );
    }

    final ticketApi = ref.watch(ticketApiProvider);
    final reservationApi = ref.watch(reservationApiProvider);
    final tickets = ref.watch(queueSyncProvider);
    final reservations = ref.watch(reservationSyncProvider);
    final pending = ref.watch(pendingReservationSummaryProvider);
    final session = ref.watch(sessionProvider);
    final localOnly = ticketApi == null && reservationApi == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisierung')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Synchronisierungsstatus',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (localOnly)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.phone_android),
                    title: Text('Lokale Demo'),
                    subtitle: Text(
                      'Es ist keine Serverübertragung eingerichtet. Änderungen bleiben auf diesem Gerät.',
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              _SyncCard(
                title: 'Warteliste · ${session.site.label}',
                icon: _ticketIcon(tickets.phase),
                status: _ticketStatus(tickets.phase),
                details: [
                  '${tickets.pending.length} ausstehend',
                  '${tickets.conflicts.length} Konflikte',
                  if (tickets.retryIn case final retry?)
                    'Neuer Versuch in ${retry.inSeconds} s',
                  if (tickets.lastSuccess case final last?)
                    'Letzter erfolgreicher Abgleich um ${_time(context, last)}',
                ],
                onRetry: ticketApi == null || tickets.busy
                    ? null
                    : () => ref.read(queueSyncProvider.notifier).run(),
              ),
              const SizedBox(height: 12),
              _SyncCard(
                title: session.sites.length > 1
                    ? 'Terminreservierungen · alle freigegebenen Standorte'
                    : 'Terminreservierungen · ${session.site.label}',
                icon: reservations.busy
                    ? Icons.sync
                    : reservations.retrySeconds == null
                    ? Icons.event_available_outlined
                    : Icons.cloud_off_outlined,
                status: _reservationStatus(
                  reservationApi != null,
                  reservations,
                  pending.asData?.value.requests,
                ),
                details: [
                  pending.when(
                    data: (summary) =>
                        '${summary.requests} offene Anfragen · ${summary.cancellations} Absagen ausstehend',
                    loading: () => 'Offene Anfragen werden gezählt …',
                    error: (_, _) =>
                        'Offene Anfragen konnten nicht gezählt werden',
                  ),
                  if (reservations.retrySeconds case final retry?)
                    'Neuer Versuch in $retry s',
                  if (pending.asData?.value.lastSuccess case final last?)
                    'Letzte bestätigte Übertragung um ${_time(context, last)}',
                ],
                onRetry: reservationApi == null || reservations.busy
                    ? null
                    : () => ref.read(reservationSyncProvider.notifier).run(),
              ),
              const SizedBox(height: 12),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Termintitel und Profile bleiben lokal. Diese Übersicht zeigt nur Abgleichstatus und Anzahlen.',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _ticketIcon(SyncPhase phase) => switch (phase) {
    SyncPhase.local => Icons.phone_android,
    SyncPhase.pending => Icons.schedule,
    SyncPhase.running => Icons.sync,
    SyncPhase.online => Icons.cloud_done_outlined,
    SyncPhase.offline => Icons.cloud_off_outlined,
    SyncPhase.storageError => Icons.error_outline,
  };

  static String _ticketStatus(SyncPhase phase) => switch (phase) {
    SyncPhase.local => 'Nur auf diesem Gerät',
    SyncPhase.pending => 'Abgleich ausstehend',
    SyncPhase.running => 'Abgleich läuft',
    SyncPhase.online => 'Mit dem Server abgeglichen',
    SyncPhase.offline => 'Server nicht erreichbar',
    SyncPhase.storageError => 'Lokalen Speicher prüfen',
  };

  static String _reservationStatus(
    bool enabled,
    ReservationSyncState state,
    int? pending,
  ) {
    if (!enabled) return 'Nur lokal gespeichert';
    if (state.busy) return 'Übertragung läuft';
    if (state.retrySeconds != null) return 'Übertragung fehlgeschlagen';
    if (pending == null) return 'Offene Anfragen werden geprüft';
    return pending > 0
        ? 'Übertragung ausstehend'
        : 'Keine offenen Übertragungen';
  }

  static String _time(BuildContext context, DateTime value) =>
      TimeOfDay.fromDateTime(value).format(context);
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({
    required this.title,
    required this.icon,
    required this.status,
    required this.details,
    required this.onRetry,
  });

  final String title;
  final IconData icon;
  final String status;
  final List<String> details;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 8),
            Text(status, style: textTheme.bodyLarge),
            for (final detail in details)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(detail, style: textTheme.bodySmall),
              ),
            if (onRetry != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.sync),
                  label: const Text('Jetzt abgleichen'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
