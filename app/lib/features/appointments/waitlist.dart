import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/practice.dart';
import '../../data/appointments/reservation_sync.dart';
import '../../data/workspace.dart';
import '../../domain/booking_schedule.dart';
import 'booking.dart';

Future<void> showAppointmentWaitlistDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!ref.read(sessionProvider).canEdit ||
      ref.read(reservationApiProvider) != null) {
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (_) => const _AppointmentWaitlistDialog(),
  );
}

class _AppointmentWaitlistDialog extends ConsumerStatefulWidget {
  const _AppointmentWaitlistDialog();

  @override
  ConsumerState<_AppointmentWaitlistDialog> createState() =>
      _AppointmentWaitlistDialogState();
}

class _AppointmentWaitlistDialogState
    extends ConsumerState<_AppointmentWaitlistDialog> {
  final title = TextEditingController(text: 'Kontrolltermin');
  DateTime firstDate = PracticeTime.midnight(PracticeTime.now(), offset: 1);
  DateTime lastDate = PracticeTime.midnight(PracticeTime.now(), offset: 14);
  int? patientId;
  int? staffId;
  int durationMinutes = appointmentSchedule.slotLength.inMinutes;
  int earliestMinute = appointmentSchedule.hours.startMinute;
  int latestMinute =
      appointmentSchedule.hours.endMinute -
      appointmentSchedule.slotLength.inMinutes;
  bool saving = false;

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  String _minute(int value) =>
      '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';

  Future<void> _selectDate({required bool first}) async {
    final value = first ? firstDate : lastDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: value,
      currentDate: PracticeTime.now(),
      firstDate: PracticeTime.midnight(PracticeTime.now()),
      lastDate: PracticeTime.midnight(PracticeTime.now(), offset: 365),
      helpText: first ? 'Erster möglicher Tag' : 'Letzter möglicher Tag',
      cancelText: 'Abbrechen',
      confirmText: 'Auswählen',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (first) {
        firstDate = PracticeTime.fromPicker(picked);
        if (lastDate.isBefore(firstDate)) lastDate = firstDate;
      } else {
        lastDate = PracticeTime.fromPicker(picked);
      }
    });
  }

  Future<void> _add(List<Patient> patients) async {
    final selectedPatientId = patientId ?? patients.firstOrNull?.id;
    if (selectedPatientId == null || saving) return;
    setState(() => saving = true);
    try {
      await ref
          .read(workspaceProvider)
          .addAppointmentWaitlistEntry(
            patientId: selectedPatientId,
            title: title.text,
            firstDate: firstDate,
            lastDate: lastDate,
            earliestMinute: earliestMinute,
            latestMinute: latestMinute,
            durationMinutes: durationMinutes,
            staffId: staffId,
          );
      if (!mounted) return;
      title.text = 'Kontrolltermin';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Zur Termin-Warteliste hinzugefügt.')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anfrage konnte nicht gespeichert werden.'),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _respond(
    AppointmentWaitlistEntry entry, {
    required bool accept,
  }) async {
    try {
      final saved = accept
          ? await ref
                .read(workspaceProvider)
                .confirmAppointmentWaitlistOffer(entry.id)
          : await ref
                .read(workspaceProvider)
                .declineAppointmentWaitlistOffer(entry.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !saved
                ? 'Das Angebot ist nicht mehr verfügbar.'
                : accept
                ? 'Termin verbindlich übernommen.'
                : 'Angebot abgelehnt; die nächste passende Person erhält es.',
          ),
        ),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Antwort konnte nicht gespeichert werden.'),
        ),
      );
    }
  }

  Future<void> _remove(AppointmentWaitlistEntry entry) async {
    try {
      final removed = await ref
          .read(workspaceProvider)
          .removeAppointmentWaitlistEntry(entry.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            removed
                ? 'Wartelistenanfrage entfernt.'
                : 'Anfrage konnte nicht mehr geändert werden.',
          ),
        ),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anfrage konnte nicht entfernt werden.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(patientsProvider);
    final staffResult = ref.watch(staffProvider);
    final entries = ref.watch(appointmentWaitlistProvider);
    final patients = profiles.asData?.value ?? const <Patient>[];
    final staff = staffResult.asData?.value ?? const <StaffMember>[];
    final patientNames = {for (final p in patients) p.id: p.name};
    final staffNames = {for (final person in staff) person.id: person.name};
    final latestOptions = [
      for (
        var minute = appointmentSchedule.hours.startMinute;
        minute <= appointmentSchedule.hours.endMinute - durationMinutes;
        minute += appointmentSchedule.slotLength.inMinutes
      )
        minute,
    ];
    final selectedLatest = latestOptions.contains(latestMinute)
        ? latestMinute
        : latestOptions.last;
    final selectedEarliest = earliestMinute > selectedLatest
        ? selectedLatest
        : earliestMinute;

    return AlertDialog(
      scrollable: true,
      title: const Text('Termin-Warteliste'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Nur lokal auf diesem Gerät. Bei einer passenden Absage erhält jeweils eine Person ein Angebot; es wird erst nach Bestätigung gebucht. Das Angebot gilt höchstens 24 Stunden und nie über den Terminbeginn hinaus.',
            ),
            const SizedBox(height: 16),
            if (patients.isEmpty)
              const Text('Lege zuerst ein fiktives Demoprofil an.')
            else ...[
              DropdownButtonFormField<int>(
                key: ValueKey('waitlist-patient-${patients.length}'),
                initialValue: patientId ?? patients.first.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Demoprofil'),
                items: [
                  for (final patient in patients)
                    DropdownMenuItem(
                      value: patient.id,
                      child: Text('${patient.name} · #${patient.id}'),
                    ),
                ],
                onChanged: (value) => setState(() => patientId = value),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: title,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Fiktiver Termintitel',
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _selectDate(first: true),
                      child: Text('Ab ${bookingDate(firstDate)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _selectDate(first: false),
                      child: Text('Bis ${bookingDate(lastDate)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                key: const ValueKey('waitlist-duration'),
                initialValue: durationMinutes,
                decoration: const InputDecoration(labelText: 'Termindauer'),
                items: [
                  for (final minutes in appointmentSchedule.durations)
                    DropdownMenuItem(
                      value: minutes,
                      child: Text('$minutes Minuten'),
                    ),
                ],
                onChanged: (value) => setState(() {
                  if (value == null) return;
                  durationMinutes = value;
                  final latest =
                      appointmentSchedule.hours.endMinute - durationMinutes;
                  if (latestMinute > latest) latestMinute = latest;
                  if (earliestMinute > latestMinute) {
                    earliestMinute = latestMinute;
                  }
                }),
              ),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: const ValueKey('waitlist-earliest'),
                      initialValue: selectedEarliest,
                      decoration: const InputDecoration(
                        labelText: 'Frühester Beginn',
                      ),
                      items: [
                        for (final minute in latestOptions)
                          DropdownMenuItem(
                            value: minute,
                            child: Text(_minute(minute)),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        if (value == null) return;
                        earliestMinute = value;
                        if (latestMinute < value) latestMinute = value;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: const ValueKey('waitlist-latest'),
                      initialValue: selectedLatest,
                      decoration: const InputDecoration(
                        labelText: 'Spätester Beginn',
                      ),
                      items: [
                        for (final minute in latestOptions.where(
                          (value) => value >= selectedEarliest,
                        ))
                          DropdownMenuItem(
                            value: minute,
                            child: Text(_minute(minute)),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        if (value != null) latestMinute = value;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                key: ValueKey('waitlist-staff-${staff.length}'),
                initialValue: staffId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Mitarbeitendenwunsch (optional)',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Beliebige Mitarbeitende'),
                  ),
                  for (final person in staff)
                    DropdownMenuItem<int?>(
                      value: person.id,
                      child: Text(person.name),
                    ),
                ],
                onChanged: (value) => setState(() => staffId = value),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: saving || patients.isEmpty
                    ? null
                    : () => _add(patients),
                icon: const Icon(Icons.playlist_add),
                label: const Text('Vormerken'),
              ),
            ],
            const Divider(height: 28),
            Text(
              'Aktive Anfragen',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            entries.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(appointmentWaitlistProvider),
                child: const Text('Warteliste erneut laden'),
              ),
              data: (items) => items.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Keine aktiven Anfragen.'),
                    )
                  : Column(
                      children: [
                        for (var index = 0; index < items.length; index++)
                          _WaitlistEntryTile(
                            entry: items[index],
                            position: index + 1,
                            patientName:
                                patientNames[items[index].patientId] ??
                                'Demoprofil gelöscht',
                            staffName: staffNames[items[index].staffId],
                            onAccept: () =>
                                _respond(items[index], accept: true),
                            onDecline: () =>
                                _respond(items[index], accept: false),
                            onRemove: () => _remove(items[index]),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Schließen'),
        ),
      ],
    );
  }
}

class _WaitlistEntryTile extends StatelessWidget {
  const _WaitlistEntryTile({
    required this.entry,
    required this.position,
    required this.patientName,
    required this.staffName,
    required this.onAccept,
    required this.onDecline,
    required this.onRemove,
  });

  final AppointmentWaitlistEntry entry;
  final int position;
  final String patientName;
  final String? staffName;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final offeredStart = entry.offeredStart;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${entry.state == AppointmentWaitlistState.offered ? 'Angebot' : 'Wartend · FIFO-Platz $position'} · $patientName',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(entry.title),
            Text(
              offeredStart == null
                  ? '${bookingDate(entry.firstDate)}–${bookingDate(entry.lastDate)} · ${_formatMinute(entry.earliestMinute)}–${_formatMinute(entry.latestMinute)} Uhr · ${entry.durationMinutes} Minuten${staffName == null ? '' : ' · $staffName'}'
                  : '${bookingDate(offeredStart)} · ${bookingTime(offeredStart)} Uhr · ${entry.durationMinutes} Minuten${entry.offerExpiresAt == null ? '' : ' · gültig bis ${bookingDate(entry.offerExpiresAt!)} ${bookingTime(entry.offerExpiresAt!)} Uhr'}',
            ),
            if (entry.state == AppointmentWaitlistState.offered)
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    onPressed: onDecline,
                    child: const Text('Ablehnen'),
                  ),
                  FilledButton(
                    onPressed: onAccept,
                    child: const Text('Annehmen'),
                  ),
                ],
              )
            else
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: onRemove,
                  child: const Text('Entfernen'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _formatMinute(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
}
