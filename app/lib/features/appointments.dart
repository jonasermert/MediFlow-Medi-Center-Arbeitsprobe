import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/practice.dart';
import '../data/workspace.dart';
import 'reminders.dart';

String _digits(int number) => number.toString().padLeft(2, '0');
String _date(DateTime day) =>
    '${_digits(day.day)}.${_digits(day.month)}.${day.year}';
String _clock(DateTime slot) => '${_digits(slot.hour)}:${_digits(slot.minute)}';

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

  Future<void> create(List<Appointment> items, List<Patient> patients) async {
    final draft = await showDialog<BookingDraft>(
      context: context,
      builder: (_) =>
          BookingDialog(day: day, occupied: items, patients: patients),
    );
    if (draft == null || !mounted) return;
    try {
      final saved = await ref
          .read(workspaceProvider)
          .book(draft.title, draft.start, patientId: draft.patientId);
      notify(
        saved ? 'Termin gespeichert' : 'Diese Uhrzeit ist bereits belegt.',
      );
    } catch (_) {
      notify('Speichern fehlgeschlagen. Bitte erneut versuchen.');
    }
  }

  Future<void> cancel(Appointment item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Termin absagen?'),
        content: Text(
          '${item.title}\n${_date(item.start)} · ${_clock(item.start)} Uhr',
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
                        label: Text(_date(day)),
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
                                : () => create(today, patients),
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
                                _clock(item.start),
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

typedef BookingDraft = ({String title, DateTime start, int? patientId});

class BookingDialog extends StatefulWidget {
  const BookingDialog({
    super.key,
    required this.day,
    required this.occupied,
    this.patients = const [],
  });
  final DateTime day;
  final List<Appointment> occupied;
  final List<Patient> patients;

  @override
  State<BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  String title = '';
  DateTime? selected;
  int? patientId;

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final slots =
        List.generate(
              20,
              (index) => DateTime(
                day.year,
                day.month,
                day.day,
                8 + index ~/ 2,
                index.isEven ? 0 : 30,
              ),
            )
            .where((slot) => !widget.occupied.any((item) => item.start == slot))
            .toList();
    return AlertDialog(
      scrollable: true,
      title: Text('Termin am ${_date(day)}'),
      content: slots.isEmpty
          ? const Text('Alle Zeiten belegt.')
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Fiktiver Titel',
                  ),
                  onChanged: (value) => setState(() => title = value.trim()),
                ),
                if (widget.patients.isNotEmpty) ...[
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: 0,
                    decoration: const InputDecoration(
                      labelText: 'Demoprofil (optional)',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text('Ohne Zuordnung'),
                      ),
                      for (final patient in widget.patients)
                        DropdownMenuItem(
                          value: patient.id,
                          child: Text(
                            '#${patient.id} · ${patient.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) => patientId = id == 0 ? null : id,
                  ),
                  const SizedBox(height: 16),
                ],
                const Text('Freie Zeiten · je 30 Minuten'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final slot in slots)
                      ChoiceChip(
                        label: Text(_clock(slot)),
                        selected: selected == slot,
                        onSelected: (_) => setState(() => selected = slot),
                      ),
                  ],
                ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        if (slots.isNotEmpty)
          FilledButton(
            onPressed: title.isEmpty || selected == null
                ? null
                : () => Navigator.pop(context, (
                    title: title,
                    start: selected!,
                    patientId: patientId,
                  )),
            child: const Text('Speichern'),
          ),
      ],
    );
  }
}
