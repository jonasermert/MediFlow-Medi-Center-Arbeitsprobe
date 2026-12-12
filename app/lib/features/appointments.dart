import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/booking_clock.dart';
import '../data/practice.dart';
import '../data/reservation_sync.dart';
import '../data/workspace.dart';
import '../domain/booking_schedule.dart';
import 'booking.dart';
import 'reminders.dart';
import 'site_availability.dart';
import 'appointments/status_history.dart';
import 'appointments/waitlist.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsState();
}

class _AppointmentsState extends ConsumerState<AppointmentsScreen> {
  // Follow the Berlin date until the user selects a specific day.
  DateTime? _selectedDay;
  Timer? waitlistRefresh;

  @override
  void initState() {
    super.initState();
    waitlistRefresh = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted &&
          ref.read(sessionProvider).canEdit &&
          ref.read(reservationApiProvider) == null) {
        ref.invalidate(appointmentWaitlistProvider);
      }
    });
  }

  @override
  void dispose() {
    waitlistRefresh?.cancel();
    super.dispose();
  }

  Future<void> selectDay(DateTime day) async {
    final date = await showDatePicker(
      context: context,
      currentDate: PracticeTime.now(),
      initialDate: day,
      firstDate: DateTime(day.year - 10),
      lastDate: DateTime(day.year + 10, 12, 31),
      helpText: 'Tag auswählen',
      cancelText: 'Abbrechen',
      confirmText: 'Auswählen',
    );
    if (date != null && mounted) {
      setState(() => _selectedDay = PracticeTime.fromPicker(date));
    }
  }

  void notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> cancel(Appointment item) async {
    final session = ref.read(sessionProvider);
    if (item.seriesId != null) {
      final scope = await chooseAppointmentSeriesScope(
        context,
        item,
        cancelling: true,
      );
      if (scope == null || !mounted || session != ref.read(sessionProvider)) {
        return;
      }
      final items = ref.read(appointmentsProvider).asData?.value ?? [];
      final affected = switch (scope) {
        AppointmentSeriesScope.single => [item],
        AppointmentSeriesScope.fromOccurrence =>
          items
              .where(
                (appointment) =>
                    appointment.seriesId == item.seriesId &&
                    appointment.seriesIndex! >= item.seriesIndex! &&
                    !appointment.start.isBefore(PracticeTime.now()),
              )
              .toList(),
        AppointmentSeriesScope.allFuture =>
          items
              .where(
                (appointment) =>
                    appointment.seriesId == item.seriesId &&
                    appointment.start.isAfter(PracticeTime.now()),
              )
              .toList(),
      };
      try {
        final removed = await ref
            .read(workspaceProvider)
            .cancelAppointmentSeries(item, scope);
        if (!removed) {
          notify('Die Serie hat sich geändert. Bitte erneut prüfen.');
          return;
        }
        final site = ref.read(sessionProvider).site;
        var reminderError = false;
        for (final appointment in affected) {
          try {
            await cancelReminder(site, appointment.id);
          } catch (_) {
            reminderError = true;
          }
        }
        notify(
          reminderError
              ? 'Terminabsage gespeichert. Mindestens eine Erinnerung konnte nicht entfernt werden.'
              : 'Terminabsage gespeichert.',
        );
      } catch (_) {
        notify('Absage fehlgeschlagen. Bitte erneut versuchen.');
      }
      return;
    }

    final discard = item.status.needsNewTime;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(discard ? 'Vormerkung entfernen?' : 'Termin absagen?'),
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
            child: Text(discard ? 'Entfernen' : 'Absagen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || session != ref.read(sessionProvider)) {
      return;
    }
    try {
      final site = ref.read(sessionProvider).site;
      final queued = await ref.read(workspaceProvider).cancel(item.id);
      final message = queued
          ? 'Absage zur Übertragung vorgemerkt'
          : discard
          ? 'Vormerkung entfernt'
          : 'Termin abgesagt';
      try {
        await cancelReminder(site, item.id);
        notify(message);
      } catch (_) {
        notify('$message. Erinnerung konnte nicht entfernt werden.');
      }
    } catch (_) {
      notify('Absage fehlgeschlagen. Bitte erneut versuchen.');
    }
  }

  Future<void> requestConfirmation(Appointment item) async {
    final site = ref.read(sessionProvider).site;
    try {
      final queued = await ref
          .read(workspaceProvider)
          .retryBooking(item, item.start);
      if (!queued) {
        notify('Der Termin hat sich geändert. Bitte erneut prüfen.');
        return;
      }
      try {
        await cancelReminder(site, item.id);
        notify(
          'Bestätigung angefragt. Erinnerungen bitte danach neu aktivieren.',
        );
      } catch (_) {
        notify('Bestätigung angefragt. Lokale Erinnerung bitte prüfen.');
      }
    } catch (_) {
      notify('Vormerkung fehlgeschlagen. Bitte erneut versuchen.');
    }
  }

  Future<void> updateProgress(
    Appointment item,
    AppointmentProgress progress,
  ) async {
    try {
      final saved = await ref
          .read(workspaceProvider)
          .updateAppointmentProgress(item.id, progress);
      if (!mounted) return;
      notify(
        saved
            ? 'Terminstatus geändert: ${progress.label}'
            : 'Der Terminstatus hat sich geändert. Bitte erneut laden.',
      );
    } catch (_) {
      notify('Terminstatus konnte nicht geändert werden.');
    }
  }

  Future<void> showProgressHistory(Appointment item) => showDialog<void>(
    context: context,
    builder: (_) => AppointmentStatusHistoryDialog(item: item),
  );

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(bookingNowProvider);
    final day = _selectedDay ?? PracticeTime.midnight(now);
    final editable = ref.watch(sessionProvider).canEdit;
    final network = ref.watch(reservationApiProvider) != null;
    final result = ref.watch(appointmentsProvider);
    final waitlist = ref.watch(appointmentWaitlistProvider);
    final profiles = ref.watch(patientsProvider);
    final staff =
        ref.watch(staffProvider).asData?.value ?? const <StaffMember>[];
    final patients = profiles.asData?.value ?? const <Patient>[];
    final aliases = {for (final p in patients) p.id: '${p.name} · #${p.id}'};
    final staffNames = {for (final person in staff) person.id: person.name};
    return Scaffold(
      appBar: AppBar(
        title: const Text('Termine'),
        actions: [
          if (editable && !network)
            IconButton(
              tooltip: 'Termin-Warteliste',
              onPressed: () => showAppointmentWaitlistDialog(context, ref),
              icon: const Icon(Icons.playlist_add_check),
            ),
          TextButton(
            onPressed: () => setState(() => _selectedDay = null),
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
                        () => _selectedDay = PracticeTime.midnight(
                          day,
                          offset: -1,
                        ),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => selectDay(day),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(bookingDate(day)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Nächster Tag',
                      onPressed: () => setState(
                        () => _selectedDay = PracticeTime.midnight(
                          day,
                          offset: 1,
                        ),
                      ),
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
                    final occupiedToday = items
                        .where((item) => DateUtils.isSameDay(item.start, day))
                        .toList();
                    final today =
                        occupiedToday
                            .where(
                              (item) => item.status != BookingStatus.offered,
                            )
                            .toList()
                          ..sort((a, b) => a.start.compareTo(b.start));
                    final other = items
                        .where(
                          (item) =>
                              item.status.needsNewTime &&
                              !DateUtils.isSameDay(item.start, day),
                        )
                        .firstOrNull;
                    return ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        if (editable && !network)
                          ...?waitlist.asData?.value
                              .where(
                                (entry) =>
                                    entry.state ==
                                        AppointmentWaitlistState.offered &&
                                    entry.offeredStart != null,
                              )
                              .map(
                                (entry) => Card(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.tertiaryContainer,
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.mark_email_unread_outlined,
                                    ),
                                    title: const Text('Neues Terminangebot'),
                                    subtitle: Text(
                                      '${bookingDate(entry.offeredStart!)} · ${bookingTime(entry.offeredStart!)} Uhr · ${entry.durationMinutes} Minuten',
                                    ),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => showAppointmentWaitlistDialog(
                                      context,
                                      ref,
                                    ),
                                  ),
                                ),
                              ),
                        if (editable) SiteAvailability(day),
                        if (editable &&
                            !network &&
                            today.any(
                              (item) =>
                                  item.status == BookingStatus.pending ||
                                  item.status == BookingStatus.cancelling,
                            ))
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Zum Übertragen der offenen Änderungen die Demo mit Serverabgleich starten.',
                            ),
                          ),
                        if (editable && other != null)
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _selectedDay = PracticeTime.midnight(
                                other.start,
                              ),
                            ),
                            icon: const Icon(Icons.event_busy_outlined),
                            label: Text(
                              'Ersatzzeit für ${bookingDate(other.start)} wählen',
                            ),
                          ),
                        if (profiles.hasError)
                          TextButton(
                            onPressed: () => ref.invalidate(patientsProvider),
                            child: const Text('Profile erneut laden'),
                          ),
                        if (editable)
                          FilledButton.icon(
                            onPressed:
                                profiles.isLoading ||
                                    !appointmentSchedule
                                        .slots(day)
                                        .any((slot) => slot.isAfter(now))
                                ? null
                                : () => showBookingForm(
                                    context,
                                    ref,
                                    day: day,
                                    appointments: occupiedToday,
                                    patients: patients,
                                  ),
                            icon: const Icon(Icons.add),
                            label: const Text('Termin anlegen'),
                          ),
                        const SizedBox(height: 16),
                        if (today.isEmpty)
                          const Center(
                            child: Text('Keine lokalen Termine an diesem Tag'),
                          ),
                        for (final item in today)
                          _AppointmentCard(
                            item: item,
                            alias: aliases[item.patientId],
                            staffName: staffNames[item.staffId],
                            onEdit:
                                editable &&
                                    !network &&
                                    item.status == BookingStatus.local &&
                                    item.start.isAfter(now)
                                ? () => showEditAppointmentForm(
                                    context,
                                    ref,
                                    item,
                                    appointments: items,
                                    patients: patients,
                                    onSaved: (date) => setState(
                                      () => _selectedDay =
                                          PracticeTime.midnight(date),
                                    ),
                                  )
                                : null,
                            onCancel:
                                editable &&
                                    item.status != BookingStatus.cancelling &&
                                    (item.seriesId == null ||
                                        item.start.isAfter(now))
                                ? () => cancel(item)
                                : null,
                            onRetry: !editable || !network
                                ? null
                                : item.status.needsNewTime
                                ? () => chooseReplacement(
                                    context,
                                    ref,
                                    item,
                                    onSaved: (date) => setState(
                                      () => _selectedDay =
                                          PracticeTime.midnight(date),
                                    ),
                                  )
                                : item.status == BookingStatus.local &&
                                      item.start.isAfter(now)
                                ? () => requestConfirmation(item)
                                : null,
                            onProgressChange:
                                editable && !network && item.status.scheduled
                                ? (progress) => updateProgress(item, progress)
                                : null,
                            onShowProgressHistory:
                                !network && item.status.scheduled
                                ? () => showProgressHistory(item)
                                : null,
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

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.item,
    required this.alias,
    required this.staffName,
    required this.onEdit,
    required this.onCancel,
    required this.onRetry,
    required this.onProgressChange,
    required this.onShowProgressHistory,
  });

  final Appointment item;
  final String? alias;
  final String? staffName;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;
  final ValueChanged<AppointmentProgress>? onProgressChange;
  final VoidCallback? onShowProgressHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = item.status;
    final end = item.start.add(Duration(minutes: item.durationMinutes));
    final color = status.needsNewTime
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final icon = switch (status) {
      BookingStatus.confirmed => Icons.check_circle_outline,
      BookingStatus.local => Icons.phone_android,
      BookingStatus.conflict || BookingStatus.expired => Icons.error_outline,
      BookingStatus.pending || BookingStatus.cancelling => Icons.schedule,
      BookingStatus.offered => Icons.mark_email_unread_outlined,
    };
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${bookingTime(item.start)}–${bookingTime(end)} Uhr · ${item.durationMinutes} Minuten',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                if (onCancel != null && status.scheduled)
                  ReminderButton(appointment: item),
                if (onEdit != null)
                  IconButton(
                    tooltip: 'Termin bearbeiten',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                if (onCancel != null)
                  IconButton(
                    tooltip: status.needsNewTime
                        ? 'Vormerkung entfernen'
                        : item.seriesId != null
                        ? 'Termin oder Serie absagen'
                        : 'Termin absagen',
                    onPressed: onCancel,
                    icon: const Icon(Icons.event_busy_outlined),
                  ),
              ],
            ),
            Text(item.title, style: theme.textTheme.titleMedium),
            if (item.seriesId != null &&
                item.seriesIndex != null &&
                item.seriesCount != null)
              Text(
                'Wöchentliche Serie · ${item.seriesIndex}/${item.seriesCount}',
                style: theme.textTheme.bodySmall,
              ),
            if (onShowProgressHistory != null)
              Row(
                children: [
                  if (onProgressChange == null)
                    Chip(label: Text(item.progress.label))
                  else
                    PopupMenuButton<AppointmentProgress>(
                      tooltip: 'Ablaufstatus ändern',
                      onSelected: onProgressChange,
                      itemBuilder: (_) => [
                        for (final progress in AppointmentProgress.values)
                          PopupMenuItem(
                            value: progress,
                            enabled: progress != item.progress,
                            child: Text(progress.label),
                          ),
                      ],
                      child: Chip(label: Text(item.progress.label)),
                    ),
                  IconButton(
                    tooltip: 'Statusverlauf anzeigen',
                    onPressed: onShowProgressHistory,
                    icon: const Icon(Icons.history),
                  ),
                ],
              ),
            if (alias != null) Text(alias!),
            if (staffName != null) Text('Mitarbeitende: $staffName'),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    status.label,
                    style: theme.textTheme.labelLarge?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (onRetry != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: onRetry,
                  child: Text(
                    status.needsNewTime
                        ? 'Neue Zeit wählen'
                        : 'Bestätigung anfragen',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
