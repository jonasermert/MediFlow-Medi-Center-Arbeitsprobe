import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/practice.dart';
import '../../data/workspace.dart';

class PatientProfile extends ConsumerWidget {
  const PatientProfile({super.key, required this.patient});

  final Patient patient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Demoprofil'),
        actions: [
          if (session.canEdit)
            IconButton(
              tooltip: 'Profil bearbeiten',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.pop(context, true),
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
                    final now = DateTime.now();
                    final linked =
                        items
                            .where((item) => item.patientId == patient.id)
                            .toList()
                          ..sort((a, b) => a.start.compareTo(b.start));
                    bool past(Appointment item) => !item.start
                        .add(const Duration(minutes: 30))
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

class _Booking extends StatelessWidget {
  const _Booking(this.item);

  final Appointment item;

  @override
  Widget build(BuildContext context) {
    final time = item.start;
    String pad(int n) => n.toString().padLeft(2, '0');
    return Card.filled(
      child: ListTile(
        leading: const Icon(Icons.calendar_today_outlined),
        title: Text(item.title),
        subtitle: Text(
          '${pad(time.day)}.${pad(time.month)}.${time.year} · ${pad(time.hour)}:${pad(time.minute)} Uhr',
        ),
      ),
    );
  }
}
