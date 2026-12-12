import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/practice.dart';
import '../data/workspace.dart';

String _digits(int number) => number.toString().padLeft(2, '0');
String bookingDate(DateTime day) =>
    '${_digits(day.day)}.${_digits(day.month)}.${day.year}';
String bookingTime(DateTime slot) =>
    '${_digits(slot.hour)}:${_digits(slot.minute)}';

Future<void> showBookingForm(
  BuildContext context,
  WidgetRef ref, {
  required DateTime day,
  required List<Appointment> appointments,
  List<Patient> patients = const [],
  Patient? fixedPatient,
}) async {
  final session = ref.read(sessionProvider);
  if (!session.canEdit) return;
  final draft = await showDialog<BookingDraft>(
    context: context,
    builder: (_) => BookingDialog(
      day: day,
      occupied: appointments,
      patients: patients,
      fixedPatient: fixedPatient,
    ),
  );
  if (draft == null ||
      !context.mounted ||
      ref.read(sessionProvider) != session) {
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    final saved = await ref
        .read(workspaceProvider)
        .book(draft.title, draft.start, patientId: draft.patientId);
    message = saved
        ? 'Termin gespeichert'
        : 'Diese Uhrzeit ist bereits belegt.';
  } catch (_) {
    message = 'Speichern fehlgeschlagen. Bitte erneut versuchen.';
  }
  if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(message)));
}

typedef BookingDraft = ({String title, DateTime start, int? patientId});

class BookingDialog extends StatefulWidget {
  const BookingDialog({
    super.key,
    required this.day,
    required this.occupied,
    this.patients = const [],
    this.fixedPatient,
  });
  final DateTime day;
  final List<Appointment> occupied;
  final List<Patient> patients;
  final Patient? fixedPatient;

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
    final occupied = widget.occupied.map((item) => item.start).toSet();
    final slots = List.generate(
      20,
      (index) => DateTime(
        day.year,
        day.month,
        day.day,
        8 + index ~/ 2,
        index.isEven ? 0 : 30,
      ),
    ).where((slot) => !occupied.contains(slot)).toList();
    return AlertDialog(
      scrollable: true,
      title: Text('Termin am ${bookingDate(day)}'),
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
                if (widget.fixedPatient case final Patient p) ...[
                  Text(
                    '#${p.id} · ${p.name}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 12),
                ] else if (widget.patients.isNotEmpty) ...[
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
                        label: Text(bookingTime(slot)),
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
                    patientId: widget.fixedPatient?.id ?? patientId,
                  )),
            child: const Text('Speichern'),
          ),
      ],
    );
  }
}
