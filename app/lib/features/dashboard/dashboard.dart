import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/appointments/booking_clock.dart';
import '../../data/practice.dart';
import '../../data/workspace.dart';
import '../../data/visits/visits.dart';
import '../../data/visits/visit_controller.dart';
import '../../data/visits/visit_sync.dart';
import 'charts.dart';
import '../sync/system_status.dart';
import '../waiting_room/queue.dart';
import '../waiting_room/sync_panel.dart';

class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(queueProvider);
    final patients = ref.watch(patientsProvider);
    final session = ref.watch(sessionProvider);
    final tasks = ref.watch(tasksProvider);
    if (session.canEdit) ref.watch(visitSyncProvider);
    final visits = ref.watch(visitsProvider).value ?? const <Visit>[];
    final agenda = ref.watch(appointmentsProvider);
    final now = ref.watch(bookingNowProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('MediFlow'),
        actions: [
          if (session.sites.length > 1)
            PopupMenuButton<Site>(
              tooltip: 'Standort wechseln',
              initialValue: session.site,
              onSelected: ref.read(sessionProvider.notifier).switchSite,
              itemBuilder: (_) => [
                for (final s in session.sites)
                  PopupMenuItem(value: s, child: Text(s.label)),
              ],
              icon: const Icon(Icons.location_on_outlined),
            ),
          IconButton(
            tooltip: 'Abmelden',
            onPressed: ref.read(sessionProvider.notifier).logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${session.site.label}  ·  ${session.role?.label}  ·  Demo',
                style: theme.textTheme.labelLarge,
              ),
              if (session.grant case final grant?)
                Text(
                  '${grant.username} · Angemeldet bis ${TimeOfDay.fromDateTime(grant.expiresAt).format(context)}',
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: 8),
              Text('Praxisübersicht', style: theme.textTheme.headlineLarge),
              if (session.canAsk) ...[
                const SizedBox(height: 16),
                Card.filled(
                  color: colors.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: const Text('Praxisassistent'),
                    subtitle: const Text('Im Handbuch fragen · Mit Quellen'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/assistant'),
                  ),
                ),
              ],
              if (session.canManageAccounts)
                Card.filled(
                  child: ListTile(
                    leading: const Icon(Icons.manage_accounts_outlined),
                    title: const Text('Konten und Rechte'),
                    subtitle: const Text('Rollen und Standorte verwalten'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/accounts'),
                  ),
                ),
              if (session.canEdit) ...[
                const SizedBox(height: 12),
                Card.filled(
                  child: ListTile(
                    leading: const Icon(Icons.sync),
                    title: const Text('Synchronisierung'),
                    subtitle: const Text(
                      'Status und offene Änderungen ansehen',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/sync'),
                  ),
                ),
              ],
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
                                '${count(Stage.waiting) + visits.where((v) => v.stage == VisitStage.waiting).length} wartend',
                                style: theme.textTheme.headlineMedium,
                              ),
                              Text(
                                '${count(Stage.called) + visits.where((v) => v.stage == VisitStage.called).length} aufgerufen  ·  ${count(Stage.done)} Beispieltickets erledigt',
                              ),
                              if (visits.isNotEmpty)
                                Text(
                                  '${visits.where((v) => v.stage == VisitStage.treating).length} in Behandlung',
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
                      const SyncPanel(compact: true),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: const Text('Termine ab heute'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/appointments'),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      child: agenda.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => const Text('Termine nicht verfügbar'),
                        data: (items) =>
                            AppointmentChart(today: now, items: items),
                      ),
                    ),
                  ],
                ),
              ),
              Card.filled(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.checklist),
                      title: const Text('Teamaufgaben'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/tasks'),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      child: tasks.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => const Text('Aufgaben nicht verfügbar'),
                        data: (items) => TaskChart(items: items),
                      ),
                    ),
                  ],
                ),
              ),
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
              if (session.canEdit)
                Card.filled(
                  child: ListTile(
                    leading: const Icon(Icons.swap_horiz),
                    title: const Text('Schichtübergabe'),
                    subtitle: const Text('Offene Punkte und Verlauf'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/handover'),
                  ),
                ),
              const StatusFooter(),
            ],
          ),
        ),
      ),
    );
  }
}
