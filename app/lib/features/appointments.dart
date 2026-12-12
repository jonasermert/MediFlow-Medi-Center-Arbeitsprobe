import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/practice.dart';
import '../data/workspace.dart';
import 'booking.dart';
import 'reminders.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsState();
}

class _AppointmentsState extends ConsumerState<AppointmentsScreen> {
  DateTime day = DateUtils.dateOnly(DateTime.now());

  Future<void> selectDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(day.year - 10),
      lastDate: DateTime(day.year + 10, 12, 31),
      helpText: 'Tag auswählen',
      cancelText: 'Abbrechen',
      confirmText: 'Auswählen',
    );
    if (date != null && mounted) setState(() => day = date);
  }

  void notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> cancel(Appointment item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Termin absagen?'),
        content: Text(
          '${item.title}\n${bookingDate(item.start)} · ${bookingTime(item.start)} Uhr',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Behalten'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Absagen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final site = ref.read(sessionProvider).site;
      await ref.read(workspaceProvider).cancel(item.id);
      try {
        await cancelReminder(site, item.id);
        notify('Termin abgesagt');
      } catch (_) {
        notify('Termin abgesagt. Erinnerung konnte nicht entfernt werden.');
      }
    } catch (_) {
      notify('Absage fehlgeschlagen. Bitte erneut versuchen.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = ref.watch(sessionProvider).canEdit;
    final result = ref.watch(appointmentsProvider);
    final profiles = ref.watch(patientsProvider);
    final patients = profiles.asData?.value ?? const <Patient>[];
    final aliases = {for (final p in patients) p.id: '${p.name} · #${p.id}'};
    return Scaffold(
      appBar: AppBar(
        title: const Text('Termine'),
        actions: [
          TextButton(
            onPressed: () =>
                setState(() => day = DateUtils.dateOnly(DateTime.now())),
            child: const Text('Heute'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Vorheriger Tag',
                      onPressed: () => setState(
                        () => day = DateUtils.addDaysToDate(day, -1),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: selectDay,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(bookingDate(day)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Nächster Tag',
                      onPressed: () =>
                          setState(() => day = DateUtils.addDaysToDate(day, 1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: result.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: FilledButton(
                      onPressed: () => ref.invalidate(appointmentsProvider),
                      child: const Text('Erneut laden'),
                    ),
                  ),
                  data: (items) {
                    final today =
                        items
                            .where(
                              (item) => DateUtils.isSameDay(item.start, day),
                            )
                            .toList()
                          ..sort((a, b) => a.start.compareTo(b.start));
                    return ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        if (profiles.hasError)
                          TextButton(
                            onPressed: () => ref.invalidate(patientsProvider),
                            child: const Text('Profile erneut laden'),
                          ),
                        if (editable)
                          FilledButton.icon(
                            onPressed: profiles.isLoading
                                ? null
                                : () => showBookingForm(
                                    context,
                                    ref,
                                    day: day,
                                    appointments: today,
                                    patients: patients,
                                  ),
                            icon: const Icon(Icons.add),
                            label: const Text('Termin anlegen'),
                          ),
                        const SizedBox(height: 16),
                        if (today.isEmpty)
                          const Center(
                            child: Text('Keine Termine an diesem Tag'),
                          ),
                        for (final item in today)
                          Card.filled(
                            child: ListTile(
                              leading: Text(
                                bookingTime(item.start),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              title: Text(item.title),
                              subtitle: Text(
                                aliases[item.patientId] ?? '30 Minuten',
                              ),
                              trailing: editable
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ReminderButton(appointment: item),
                                        IconButton(
                                          tooltip: 'Termin absagen',
                                          onPressed: () => cancel(item),
                                          icon: const Icon(
                                            Icons.event_busy_outlined,
                                          ),
                                        ),
                                      ],
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
