import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/practice.dart';
import '../data/reservation_api.dart';
import '../data/reservation_sync.dart';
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
  Appointment? retry,
  ValueChanged<DateTime>? onSaved,
}) async {
  final session = ref.read(sessionProvider);
  if (!session.canEdit) return;
  final sync = ref.read(reservationApiProvider) != null;
  final localStaffMode = !sync;
  final List<StaffMember> localStaff;
  try {
    localStaff = localStaffMode
        ? await ref.read(staffProvider.future)
        : const [];
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Team konnte nicht geladen werden.')),
      );
    }
    return;
  }
  if (!context.mounted || ref.read(sessionProvider) != session) return;
  final draft = await showDialog<BookingDraft>(
    context: context,
    builder: (_) => Consumer(
      builder: (context, dialogRef, _) {
        final availability = dialogRef.watch(
          dayAvailabilityProvider(DateUtils.dateOnly(day)),
        );
        if (availability.hasError) {
          return AlertDialog(
            title: const Text('Zeiten konnten nicht geladen werden'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Schließen'),
              ),
              FilledButton(
                onPressed: () => dialogRef.invalidate(
                  dayAvailabilityProvider(DateUtils.dateOnly(day)),
                ),
                child: const Text('Erneut laden'),
              ),
            ],
          );
        }
        return BookingDialog(
          day: day,
          occupied: appointments,
          patients: patients,
          fixedPatient: fixedPatient,
          site: session.site,
          availability: availability.asData?.value,
          connectedMode: sync,
          localStaffMode: localStaffMode,
          localStaff: localStaff,
          retry: retry,
        );
      },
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
    final workspace = ref.read(workspaceProvider);
    final saved = retry == null
        ? await workspace.book(
            draft.title,
            draft.start,
            patientId: draft.patientId,
            staffId: draft.staffId,
          )
        : await workspace.retryBooking(retry, draft.start);
    if (saved && context.mounted) onSaved?.call(draft.start);
    message = !saved
        ? 'Diese Uhrzeit ist nicht mehr verfügbar.'
        : sync
        ? 'Termin vorgemerkt. Der Server prüft die Zeit.'
        : 'Termin lokal gespeichert';
  } catch (_) {
    message = 'Speichern fehlgeschlagen. Bitte erneut versuchen.';
  }
  if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(message)));
}

Future<void> chooseReplacement(
  BuildContext context,
  WidgetRef ref,
  Appointment item, {
  ValueChanged<DateTime>? onSaved,
}) async {
  final session = ref.read(sessionProvider);
  final today = DateUtils.dateOnly(DateTime.now());
  final day = await showDatePicker(
    context: context,
    initialDate: item.start.isBefore(today) ? today : item.start,
    firstDate: today,
    lastDate: DateTime(today.year + 10, 12, 31),
    helpText: 'Ersatztermin wählen',
    confirmText: 'Weiter',
    cancelText: 'Abbrechen',
  );
  if (day == null || !context.mounted || ref.read(sessionProvider) != session) {
    return;
  }
  await showBookingForm(
    context,
    ref,
    day: day,
    retry: item,
    onSaved: onSaved,
    appointments: ref.read(appointmentsProvider).asData?.value ?? [],
  );
}

typedef BookingDraft = ({
  String title,
  DateTime start,
  int? patientId,
  int? staffId,
});

class BookingDialog extends StatefulWidget {
  const BookingDialog({
    super.key,
    required this.day,
    required this.occupied,
    this.patients = const [],
    this.fixedPatient,
    this.retry,
    this.site,
    this.availability,
    this.connectedMode = false,
    this.localStaffMode = false,
    this.localStaff = const [],
  });
  final DateTime day;
  final List<Appointment> occupied;
  final List<Patient> patients;
  final Patient? fixedPatient;
  final Appointment? retry;
  final Site? site;
  final DayAvailability? availability;
  final bool connectedMode;
  final bool localStaffMode;
  final List<StaffMember> localStaff;

  @override
  State<BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  late String title = widget.retry?.title ?? '';
  DateTime? selected;
  int? patientId;
  int? selectedStaffId;

  @override
  void initState() {
    super.initState();
    selectedStaffId =
        widget.retry?.staffId ??
        (widget.localStaff.isEmpty ? null : widget.localStaff.first.id);
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final occupied = widget.occupied.map((item) => item.start).toSet();
    final blocked = widget.connectedMode
        ? widget.availability?.occupied[widget.site] ?? const <String>{}
        : const <String>{};
    final now = DateTime.now();
    final checking = widget.connectedMode && widget.availability == null;
    final slots = daySlots(day)
        .where(
          (slot) =>
              (widget.localStaffMode
                  ? selectedStaffId != null &&
                        !widget.occupied.any(
                          (item) =>
                              item.start == slot &&
                              (item.staffId == null ||
                                  item.staffId == selectedStaffId),
                        )
                  : !occupied.contains(slot)) &&
              !blocked.contains(slotKey(slot)) &&
              slot.isAfter(now),
        )
        .toList();
    return AlertDialog(
      scrollable: true,
      title: Text('Termin am ${bookingDate(day)}'),
      content: widget.localStaffMode && widget.localStaff.isEmpty
          ? const Text('Füge im Team zuerst ein Teammitglied hinzu.')
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.localStaffMode) ...[
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: selectedStaffId,
                    decoration: const InputDecoration(
                      labelText: 'Mitarbeitende',
                    ),
                    items: [
                      for (final member in widget.localStaff)
                        DropdownMenuItem(
                          value: member.id,
                          child: Text(member.name),
                        ),
                    ],
                    onChanged: (id) => setState(() {
                      selectedStaffId = id;
                      selected = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                ],
                if (slots.isEmpty)
                  const Text(
                    'Keine freie Zeit mehr. Bitte einen anderen Tag oder ein anderes Teammitglied wählen.',
                  ),
                if (widget.site case final Site site)
                  Text(
                    site.label,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                if (widget.connectedMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(switch (widget.availability?.source) {
                      AvailabilitySource.server =>
                        'Die Buchung gilt nach Serverbestätigung.',
                      AvailabilitySource.offline =>
                        'Offline · Die Zeit wird vorläufig vorgemerkt.',
                      _ => 'Verfügbarkeit wird geprüft …',
                    }),
                  ),
                if (widget.retry case final Appointment previous)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(previous.title),
                  )
                else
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
                        onSelected: checking
                            ? null
                            : (_) => setState(() => selected = slot),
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
            onPressed: checking || title.isEmpty || !slots.contains(selected)
                ? null
                : () => Navigator.pop(context, (
                    title: title,
                    start: selected!,
                    patientId: widget.fixedPatient?.id ?? patientId,
                    staffId: widget.localStaffMode ? selectedStaffId : null,
                  )),
            child: Text(widget.connectedMode ? 'Vormerken' : 'Speichern'),
          ),
      ],
    );
  }
}
