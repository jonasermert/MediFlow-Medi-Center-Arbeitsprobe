import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/booking_clock.dart';
import '../data/practice.dart';
import '../data/reservation_sync.dart';
import '../data/workspace.dart';
import '../domain/booking_schedule.dart';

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
  Appointment? editing,
  AppointmentSeriesScope editScope = AppointmentSeriesScope.single,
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
          dayAvailabilityProvider(PracticeTime.midnight(day)),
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
                  dayAvailabilityProvider(PracticeTime.midnight(day)),
                ),
                child: const Text('Erneut laden'),
              ),
            ],
          );
        }
        return BookingDialog(
          day: day,
          now: dialogRef.watch(bookingNowProvider),
          occupied: appointments,
          patients: patients,
          fixedPatient: fixedPatient,
          site: session.site,
          availability: availability.asData?.value,
          connectedMode: sync,
          localStaffMode: localStaffMode,
          localStaff: localStaff,
          retry: retry,
          editing: editing,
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
    final saved = editing != null
        ? await workspace.updateAppointment(
            editing,
            title: draft.title,
            start: draft.start,
            patientId: draft.patientId,
            staffId: draft.staffId,
            durationMinutes: draft.durationMinutes,
            scope: editScope,
          )
        : retry == null
        ? await workspace.book(
            draft.title,
            draft.start,
            patientId: draft.patientId,
            staffId: draft.staffId,
            durationMinutes: draft.durationMinutes,
            seriesCount: draft.seriesCount,
          )
        : await workspace.retryBooking(retry, draft.start);
    if (saved && context.mounted) onSaved?.call(draft.start);
    message = !saved
        ? editScope == AppointmentSeriesScope.allFuture
              ? 'Die Änderung kollidiert oder würde eine zukünftige Wiederholung in die Vergangenheit verschieben.'
              : 'Die Änderung kollidiert mit einem anderen Termin oder ist nicht mehr verfügbar.'
        : editing != null
        ? 'Terminänderung gespeichert.'
        : sync
        ? 'Termin vorgemerkt. Der Server prüft die Zeit.'
        : draft.seriesCount > 1
        ? 'Terminserie lokal gespeichert.'
        : 'Termin lokal gespeichert';
  } catch (_) {
    message = 'Speichern fehlgeschlagen. Bitte erneut versuchen.';
  }
  if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(message)));
}

Future<AppointmentSeriesScope?> chooseAppointmentSeriesScope(
  BuildContext context,
  Appointment item, {
  required bool cancelling,
}) async {
  var selected = AppointmentSeriesScope.single;
  return showDialog<AppointmentSeriesScope>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(cancelling ? 'Serie absagen' : 'Serie bearbeiten'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${item.title}\n${bookingDate(item.start)} · ${bookingTime(item.start)} Uhr',
              ),
            ),
            if (!cancelling)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Bei einer Serienänderung dient dieser Termin als Wochenanker. Bereits vergangene Termine bleiben unverändert.',
                ),
              ),
            for (final (scope, title, subtitle)
                in <(AppointmentSeriesScope, String, String)>[
                  (
                    AppointmentSeriesScope.single,
                    'Nur diesen Termin',
                    'Alle übrigen Wiederholungen bleiben unverändert.',
                  ),
                  (
                    AppointmentSeriesScope.fromOccurrence,
                    'Diesen und folgende Termine',
                    'Änderungen beginnen bei dieser Wiederholung.',
                  ),
                  (
                    AppointmentSeriesScope.allFuture,
                    'Alle zukünftigen Termine',
                    'Auch zukünftige Wiederholungen vor diesem Termin werden angepasst.',
                  ),
                ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  selected == scope
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(title),
                subtitle: Text(subtitle),
                onTap: () => setDialogState(() => selected = scope),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, selected),
            child: Text(cancelling ? 'Absagen' : 'Weiter'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showEditAppointmentForm(
  BuildContext context,
  WidgetRef ref,
  Appointment item, {
  required List<Appointment> appointments,
  List<Patient> patients = const [],
  ValueChanged<DateTime>? onSaved,
}) async {
  final session = ref.read(sessionProvider);
  if (!session.canEdit ||
      ref.read(reservationApiProvider) != null ||
      item.status != BookingStatus.local) {
    return;
  }
  final scope = item.seriesId == null
      ? AppointmentSeriesScope.single
      : await chooseAppointmentSeriesScope(context, item, cancelling: false);
  if (scope == null ||
      !context.mounted ||
      ref.read(sessionProvider) != session) {
    return;
  }
  final today = PracticeTime.midnight(PracticeTime.now());
  final day = await showDatePicker(
    context: context,
    currentDate: today,
    initialDate: item.start.isBefore(today) ? today : item.start,
    firstDate: today,
    lastDate: DateTime(today.year + 10, 12, 31),
    helpText: 'Terminzeit wählen',
    confirmText: 'Weiter',
    cancelText: 'Abbrechen',
  );
  if (day == null || !context.mounted || ref.read(sessionProvider) != session) {
    return;
  }
  await showBookingForm(
    context,
    ref,
    day: PracticeTime.fromPicker(day),
    appointments: appointments,
    patients: patients,
    editing: item,
    editScope: scope,
    onSaved: onSaved,
  );
}

Future<void> chooseReplacement(
  BuildContext context,
  WidgetRef ref,
  Appointment item, {
  ValueChanged<DateTime>? onSaved,
}) async {
  final session = ref.read(sessionProvider);
  final today = PracticeTime.midnight(PracticeTime.now());
  final day = await showDatePicker(
    context: context,
    currentDate: today,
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
    day: PracticeTime.fromPicker(day),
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
  int durationMinutes,
  int seriesCount,
});

class BookingDialog extends StatefulWidget {
  const BookingDialog({
    super.key,
    required this.day,
    required this.occupied,
    this.now,
    this.patients = const [],
    this.fixedPatient,
    this.retry,
    this.editing,
    this.site,
    this.availability,
    this.connectedMode = false,
    this.localStaffMode = false,
    this.localStaff = const [],
  });
  final DateTime day;
  final DateTime? now;
  final List<Appointment> occupied;
  final List<Patient> patients;
  final Patient? fixedPatient;
  final Appointment? retry;
  final Appointment? editing;
  final Site? site;
  final DayAvailability? availability;
  final bool connectedMode;
  final bool localStaffMode;
  final List<StaffMember> localStaff;

  @override
  State<BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  late String title = widget.retry?.title ?? widget.editing?.title ?? '';
  DateTime? selected;
  int? patientId;
  int? selectedStaffId;
  late int selectedDurationMinutes =
      widget.retry?.durationMinutes ?? widget.editing?.durationMinutes ?? 30;
  bool repeatWeekly = false;
  int seriesCount = 4;

  bool _overlaps(DateTime slot, Appointment appointment) {
    final slotEnd = slot.add(Duration(minutes: selectedDurationMinutes));
    final appointmentEnd = appointment.start.add(
      Duration(minutes: appointment.durationMinutes),
    );
    return slot.isBefore(appointmentEnd) && slotEnd.isAfter(appointment.start);
  }

  @override
  void initState() {
    super.initState();
    patientId = widget.editing?.patientId;
    selectedStaffId =
        widget.retry?.staffId ??
        widget.editing?.staffId ??
        (widget.localStaff.isEmpty ? null : widget.localStaff.first.id);
    if (widget.editing case final Appointment appointment) {
      selected = PracticeTime.at(
        widget.day.year,
        widget.day.month,
        widget.day.day,
        appointment.start.hour,
        appointment.start.minute,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final blocked = widget.connectedMode
        ? widget.availability?.occupied[widget.site] ?? const <String>{}
        : const <String>{};
    final now = widget.now ?? PracticeTime.now();
    final checking = widget.connectedMode && widget.availability == null;
    final slots = appointmentSchedule
        .slots(day, durationMinutes: selectedDurationMinutes)
        .where((slot) {
          final conflicts = widget.occupied.any(
            (item) =>
                _overlaps(slot, item) &&
                item.id != widget.editing?.id &&
                !(widget.editing?.seriesId != null &&
                    item.seriesId == widget.editing?.seriesId) &&
                (!widget.localStaffMode ||
                    item.staffId == null ||
                    item.staffId == selectedStaffId),
          );
          final staffSelected =
              !widget.localStaffMode || selectedStaffId != null;
          return staffSelected &&
              !conflicts &&
              !blocked.contains(slotKey(slot)) &&
              slot.isAfter(now);
        })
        .toList();
    return AlertDialog(
      scrollable: true,
      title: Text(
        '${widget.editing == null ? 'Termin am' : 'Termin bearbeiten ·'} ${bookingDate(day)}',
      ),
      content: widget.localStaffMode && widget.localStaff.isEmpty
          ? const Text('Füge im Team zuerst ein Teammitglied hinzu.')
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.localStaffMode) ...[
                  DropdownButtonFormField<int>(
                    key: const ValueKey('booking-staff'),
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
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    key: const ValueKey('booking-duration'),
                    isExpanded: true,
                    initialValue: selectedDurationMinutes,
                    decoration: const InputDecoration(labelText: 'Termindauer'),
                    items: [
                      for (final minutes in appointmentSchedule.durations)
                        DropdownMenuItem(
                          value: minutes,
                          child: Text('$minutes Minuten'),
                        ),
                    ],
                    onChanged: (duration) => setState(() {
                      if (duration == null) return;
                      selectedDurationMinutes = duration;
                      selected = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.localStaffMode &&
                    widget.editing == null &&
                    widget.retry == null) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Wöchentlich wiederholen'),
                    value: repeatWeekly,
                    onChanged: (value) => setState(() {
                      repeatWeekly = value;
                    }),
                  ),
                  if (repeatWeekly)
                    DropdownButtonFormField<int>(
                      key: const ValueKey('booking-series-count'),
                      isExpanded: true,
                      initialValue: seriesCount,
                      decoration: const InputDecoration(
                        labelText: 'Anzahl Termine (inklusive des ersten)',
                      ),
                      items: [
                        for (var count = 2; count <= 12; count++)
                          DropdownMenuItem(
                            value: count,
                            child: Text('$count Termine'),
                          ),
                      ],
                      onChanged: (count) => setState(() {
                        if (count != null) seriesCount = count;
                      }),
                    ),
                  const SizedBox(height: 8),
                ],
                if (slots.isEmpty)
                  const Text(
                    'Keine passende Zeit für diese Dauer. Bitte einen anderen Tag oder ein anderes Teammitglied wählen.',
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
                  TextFormField(
                    initialValue: title,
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
                    initialValue: patientId ?? 0,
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
                Text(
                  'Freie Startzeiten · ${appointmentSchedule.slotLength.inMinutes}-Minuten-Raster · Europe/Berlin',
                ),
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
                    durationMinutes: selectedDurationMinutes,
                    seriesCount: repeatWeekly ? seriesCount : 1,
                  )),
            child: Text(
              widget.editing != null
                  ? 'Änderungen speichern'
                  : repeatWeekly
                  ? 'Serie anlegen'
                  : widget.connectedMode
                  ? 'Vormerken'
                  : 'Speichern',
            ),
          ),
      ],
    );
  }
}
