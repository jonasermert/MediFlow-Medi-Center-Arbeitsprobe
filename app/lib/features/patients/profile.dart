import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/appointments/booking_clock.dart';
import '../../data/practice.dart';
import '../../data/appointments/reservation_sync.dart';
import '../../data/workspace.dart';
import '../../domain/booking_schedule.dart';
import '../appointments/status_history.dart';
import '../appointments/booking.dart';

class PatientProfile extends ConsumerWidget {
  const PatientProfile({
    super.key,
    required this.patient,
    this.onClose,
    this.onEdit,
    this.onRemove,
  });

  final Patient patient;
  final VoidCallback? onClose;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;

  Future<void> _plan(
    BuildContext context,
    WidgetRef ref,
    List<Appointment> items,
  ) async {
    final today = PracticeTime.midnight(PracticeTime.now());
    final day = await showDatePicker(
      context: context,
      currentDate: today,
      initialDate: PracticeTime.midnight(today, offset: 1),
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
      helpText: 'Termin planen',
      confirmText: 'Weiter',
      cancelText: 'Abbrechen',
    );
    if (day == null || !context.mounted) return;
    await showBookingForm(
      context,
      ref,
      day: PracticeTime.fromPicker(day),
      appointments: items,
      fixedPatient: patient,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final now = ref.watch(bookingNowProvider);
    return Scaffold(
      appBar: AppBar(
        leading: onClose == null
            ? null
            : IconButton(
                tooltip: 'Zur Kartei',
                icon: const Icon(Icons.arrow_back),
                onPressed: onClose,
              ),
        title: const Text('Demoprofil'),
        actions: [
          if (session.canEdit && onEdit != null)
            IconButton(
              tooltip: 'Profil bearbeiten',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
          if (session.canEdit && onRemove != null)
            IconButton(
              tooltip: 'Profil löschen',
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ref
                .watch(appointmentsProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: FilledButton(
                      onPressed: () => ref.invalidate(appointmentsProvider),
                      child: const Text('Termine erneut laden'),
                    ),
                  ),
                  data: (items) {
                    final linked =
                        items
                            .where(
                              (item) =>
                                  item.patientId == patient.id &&
                                  item.status != BookingStatus.offered,
                            )
                            .toList()
                          ..sort((a, b) => a.start.compareTo(b.start));
                    bool past(Appointment item) => !item.start
                        .add(Duration(minutes: item.durationMinutes))
                        .isAfter(now);
                    final upcoming = linked.where((item) => !past(item));
                    final previous = linked.reversed.where(past);
                    final theme = Theme.of(context);
                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Card(
                          color: theme.colorScheme.primaryContainer,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  patient.name,
                                  style: theme.textTheme.headlineSmall,
                                ),
                                Text('${session.site.label} · #${patient.id}'),
                              ],
                            ),
                          ),
                        ),
                        if (session.canEdit)
                          FilledButton.icon(
                            onPressed: () => _plan(context, ref, items),

                            icon: const Icon(Icons.add),
                            label: const Text('Termin planen'),
                          ),
                        const SizedBox(height: 24),
                        Text(
                          'Aktuelle und kommende Termine',
                          style: theme.textTheme.titleMedium,
                        ),
                        if (upcoming.isEmpty)
                          const Text('Keine Termine geplant.'),
                        for (final item in upcoming) _Booking(item),
                        const SizedBox(height: 24),
                        Text(
                          'Terminhistorie',
                          style: theme.textTheme.titleMedium,
                        ),
                        if (previous.isEmpty)
                          const Text('Keine vergangenen Termine.'),
                        for (final item in previous) _Booking(item),
                      ],
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }
}

class _Booking extends ConsumerWidget {
  const _Booking(this.item);

  final Appointment item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final time = item.start;
    final end = time.add(Duration(minutes: item.durationMinutes));
    final staffName = ref
        .watch(staffProvider)
        .asData
        ?.value
        .where((member) => member.id == item.staffId)
        .firstOrNull
        ?.name;
    final canRetry =
        item.status.needsNewTime &&
        ref.watch(sessionProvider).canEdit &&
        ref.watch(reservationApiProvider) != null;
    final local = ref.watch(reservationApiProvider) == null;
    String pad(int n) => n.toString().padLeft(2, '0');
    return Card.filled(
      child: ListTile(
        leading: const Icon(Icons.calendar_today_outlined),
        title: Text(item.title),
        subtitle: Text(
          [
            '${pad(time.day)}.${pad(time.month)}.${time.year} · ${pad(time.hour)}:${pad(time.minute)}–${pad(end.hour)}:${pad(end.minute)} Uhr · ${item.durationMinutes} Minuten',
            if (staffName != null) 'Mitarbeitende: $staffName',
            item.status.label,
            if (local && item.status.scheduled)
              'Ablaufstatus: ${item.progress.label}',
          ].join('\n'),
        ),
        onTap: canRetry ? () => chooseReplacement(context, ref, item) : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canRetry)
              const Icon(
                Icons.edit_calendar_outlined,
                semanticLabel: 'Neue Zeit wählen',
              ),
            if (local && item.status.scheduled)
              IconButton(
                tooltip: 'Statusverlauf anzeigen',
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => AppointmentStatusHistoryDialog(item: item),
                ),
                icon: const Icon(Icons.history),
              ),
          ],
        ),
      ),
    );
  }
}
