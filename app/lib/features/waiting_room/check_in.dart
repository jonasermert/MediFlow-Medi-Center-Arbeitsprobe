import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/booking_clock.dart';
import '../../data/practice.dart';
import '../../data/visits.dart';
import '../../data/visit_controller.dart';
import '../../data/workspace.dart';
import '../../domain/booking_schedule.dart';

class VisitPanel extends ConsumerWidget {
  const VisitPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);
    final session = ref.watch(sessionProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          icon: const Icon(Icons.person_add_alt),
          label: const Text('Check-in'),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => _CheckIn(session),
          ),
        ),
        visits.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(visitsProvider),
            child: const Text('Besuche erneut laden'),
          ),
          data: (items) => Column(
            children: [
              for (final visit in items)
                _VisitCard(visit, key: ValueKey(visit.id)),
            ],
          ),
        ),
      ],
    );
  }
}

class _VisitCard extends ConsumerWidget {
  const _VisitCard(this.visit, {super.key});
  final Visit visit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(visitControllerProvider);
    Future<void> change(VisitStage next) async {
      try {
        await controller.advance(visit, next);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e is FormatException ? e.message : 'Änderung fehlgeschlagen.',
              ),
            ),
          );
        }
      }
    }

    final (label, next) = switch (visit.stage) {
      VisitStage.waiting => ('Aufrufen', VisitStage.called),
      VisitStage.called => ('Behandlung starten', VisitStage.treating),
      _ => ('Abschließen', VisitStage.done),
    };
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${visit.code} · ${visit.stage.label}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${visit.area.label} · seit ${slotKey(visit.arrived).substring(11)} Uhr',
            ),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: () => change(next),
                  child: Text(label),
                ),
                if (visit.stage == VisitStage.waiting)
                  TextButton(
                    onPressed: () => change(VisitStage.voided),
                    child: const Text('Check-in zurücknehmen'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckIn extends ConsumerStatefulWidget {
  const _CheckIn(this.session);
  final Session session;
  @override
  ConsumerState<_CheckIn> createState() => _CheckInState();
}

class _CheckInState extends ConsumerState<_CheckIn> {
  String query = '';
  int? patient, booking;
  VisitArea area = VisitArea.main;
  bool busy = false;
  String? error;
  Future<void> save() async {
    if (busy ||
        patient == null ||
        !identical(ref.read(sessionProvider), widget.session)) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(visitControllerProvider).arrive(patient!, booking, area);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is FormatException ? e.message : 'Check-in fehlgeschlagen.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!identical(ref.watch(sessionProvider), widget.session)) {
      return AlertDialog(
        title: const Text('Sitzung gewechselt'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Schließen'),
          ),
        ],
      );
    }
    final patients = ref.watch(patientsProvider);
    final bookings = ref.watch(appointmentsProvider);
    final now = ref.watch(bookingNowProvider);
    final choices = bookings.value ?? const <Appointment>[];
    final matches = todaysBookings(choices, patient ?? -1, now);
    final available =
        patients.hasValue &&
        bookings.hasValue &&
        !patients.hasError &&
        !bookings.hasError;
    final profiles = (patients.value ?? const <Patient>[])
        .where((p) => p.name.toLowerCase().contains(query.trim().toLowerCase()))
        .toList();
    return AlertDialog(
      scrollable: true,
      title: const Text('Ankunft erfassen'),
      content: SizedBox(
        width: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.session.site.label),
            if (patients.hasError || bookings.hasError)
              TextButton(
                onPressed: () {
                  ref.invalidate(patientsProvider);
                  ref.invalidate(appointmentsProvider);
                },
                child: const Text('Daten erneut laden'),
              )
            else if (!available)
              const LinearProgressIndicator()
            else ...[
              TextField(
                enabled: !busy,
                decoration: const InputDecoration(labelText: 'Profil suchen'),
                onChanged: (v) => setState(() {
                  query = v;
                  patient = null;
                  booking = null;
                }),
              ),
              if (profiles.isEmpty) const Text('Kein Profil gefunden.'),
              for (final p in profiles.take(6))
                ListTile(
                  selected: patient == p.id,
                  title: Text(p.name),
                  trailing: patient == p.id ? const Icon(Icons.check) : null,
                  onTap: busy
                      ? null
                      : () => setState(() {
                          patient = p.id;
                          booking = todaysBookings(
                            choices,
                            p.id,
                            now,
                          ).firstOrNull?.id;
                          error = null;
                        }),
                ),
              if (profiles.length > 6) const Text('Bitte Suche eingrenzen.'),
              if (patient != null) ...[
                const Text('Besuchsart'),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Ohne Termin'),
                      selected: booking == null,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => booking = null),
                    ),
                    for (final b in matches)
                      ChoiceChip(
                        label: Text(
                          '${slotKey(b.start).substring(11)} · ${b.title}',
                        ),
                        selected: booking == b.id,
                        onSelected: busy
                            ? null
                            : (_) => setState(() => booking = b.id),
                      ),
                  ],
                ),
                const Text('Zuweisung'),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final option in VisitArea.values)
                      ChoiceChip(
                        label: Text(option.label),
                        selected: area == option,
                        onSelected: busy
                            ? null
                            : (_) => setState(() => area = option),
                      ),
                  ],
                ),
              ],
            ],
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed:
              !busy &&
                  available &&
                  patient != null &&
                  (booking == null || matches.any((b) => b.id == booking))
              ? save
              : null,
          child: const Text('Einchecken'),
        ),
      ],
    );
  }
}
