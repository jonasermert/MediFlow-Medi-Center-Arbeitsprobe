import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/workspace.dart';
import '../booking.dart';

class AppointmentStatusHistoryDialog extends ConsumerWidget {
  const AppointmentStatusHistoryDialog({super.key, required this.item});

  final Appointment item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(appointmentStatusHistoryProvider(item.id));
    return AlertDialog(
      title: const Text('Statusverlauf'),
      content: SizedBox(
        width: 360,
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => TextButton(
            onPressed: () =>
                ref.invalidate(appointmentStatusHistoryProvider(item.id)),
            child: const Text('Verlauf erneut laden'),
          ),
          data: (changes) => changes.isEmpty
              ? const Text('Noch keine Statusänderungen.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final change in changes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${change.previous.label} → ${change.next.label}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${bookingDate(change.changedAt)} · ${bookingTime(change.changedAt)} Uhr · ${change.actor}',
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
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
