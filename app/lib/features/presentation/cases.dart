import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/workspace.dart';
import '../waiting_room/queue.dart';
import 'run.dart';

class _Panel extends StatelessWidget {
  const _Panel(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: children,
        ),
      ),
    );
  }
}

class _Action extends StatefulWidget {
  const _Action(this.label, this.run);
  final String label;
  final Future<void> Function()? run;

  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
  bool _busy = false;

  Future<void> _execute() async {
    final run = widget.run;
    if (_busy || run == null) return;
    setState(() => _busy = true);
    try {
      await run();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Änderung fehlgeschlagen. Bitte den Rundgang zurücksetzen.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: _busy || widget.run == null ? null : _execute,
    child: Text(widget.label, textAlign: TextAlign.center),
  );
}

Widget _loading() => const LinearProgressIndicator();
Widget _error(Object error, StackTrace stack) =>
    const Text('Daten nicht verfügbar. Bitte den Rundgang zurücksetzen.');

class QueueCase extends ConsumerWidget {
  const QueueCase({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(queueProvider)
        .when(
          loading: _loading,
          error: _error,
          data: (tickets) {
            final controller = ref.read(queueProvider.notifier);
            final called = tickets['A12'] == Stage.called;
            final waiting = tickets.values
                .where((s) => s == Stage.waiting)
                .length;
            final theme = Theme.of(context);
            return _Panel([
              Text(
                'Nürnberg Mitte · Wartezimmer',
                style: theme.textTheme.labelLarge,
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'A12',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      tickets['A12']!.label,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const Divider(height: 1),
              Semantics(
                liveRegion: true,
                child: Text(
                  '$waiting wartend · ${tickets.length - waiting} aufgerufen',
                ),
              ),
              if (called)
                _Action(
                  'Aufruf zurücknehmen',
                  controller.canUndo ? controller.undo : null,
                )
              else
                _Action('A12 aufrufen', () => controller.advance('A12')),
            ]);
          },
        );
  }
}

class BookingCase extends ConsumerWidget {
  const BookingCase(this.reservations, {super.key});
  final TourReservations reservations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(appointmentsProvider)
        .when(
          loading: _loading,
          error: _error,
          data: (items) {
            final item = items.firstOrNull;
            final workspace = ref.read(workspaceProvider);
            final theme = Theme.of(context);
            final status = item?.status;
            final confirmed = status == BookingStatus.confirmed;
            final time = item?.start == reservations.replacement
                ? '09:30'
                : '09:00';
            return _Panel([
              Text('Mira Demo · morgen', style: theme.textTheme.labelLarge),
              Text('$time Uhr', style: theme.textTheme.headlineMedium),
              Semantics(
                liveRegion: true,
                child: Text(
                  status?.label ?? 'Noch keine Vormerkung',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: status == BookingStatus.conflict
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
              if (item == null)
                _Action('09:00 vormerken', () async {
                  final saved = await workspace.book(
                    'Rücksprache',
                    reservations.first,
                    patientId: 1,
                  );
                  if (!saved) throw StateError('Belegt');
                })
              else if (item.status.needsNewTime)
                _Action('09:30 anfragen', () async {
                  final saved = await workspace.retryBooking(
                    item,
                    reservations.replacement,
                  );
                  if (!saved) throw StateError('Belegt');
                })
              else if (confirmed)
                Text(
                  'Der Ersatztermin ist bestätigt. Die Zuordnung zu Profil #${item.patientId} ist erhalten geblieben.',
                )
              else
                const LinearProgressIndicator(),
              const Text('Simulierte Antwort des zweiten Empfangsplatzes'),
            ]);
          },
        );
  }
}

class TeamCase extends ConsumerWidget {
  const TeamCase({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    final staff = ref.watch(staffProvider);
    if (tasks.hasError || staff.hasError) {
      return const Text(
        'Team nicht verfügbar. Bitte den Rundgang zurücksetzen.',
      );
    }
    if (!tasks.hasValue || !staff.hasValue) return _loading();
    final task = tasks.requireValue.firstWhere(
      (t) => t.title == 'Tagesplan prüfen',
    );
    final team = staff.requireValue;
    final workspace = ref.read(workspaceProvider);
    final assigned = team
        .where((member) => member.id == task.staffId)
        .firstOrNull;
    return _Panel([
      Text(task.title, style: Theme.of(context).textTheme.titleLarge),
      Semantics(
        liveRegion: true,
        child: Text(
          '${task.done ? 'Erledigt' : 'Offen'} · ${assigned?.name ?? 'Noch nicht zugewiesen'}',
        ),
      ),
      if (assigned == null)
        for (final member in team)
          _Action(
            'An ${member.name} übergeben',
            () => workspace.assign(task.id, member.id),
          )
      else ...[
        _Action(
          task.done ? 'Aufgabe wieder öffnen' : 'Aufgabe abschließen',
          () => workspace.toggle(task.id, !task.done),
        ),
        if (!task.done)
          TextButton(
            onPressed: () => workspace.assign(task.id, null),
            child: const Text('Zuordnung aufheben'),
          ),
      ],
    ]);
  }
}
