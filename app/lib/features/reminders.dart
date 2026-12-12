import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/booking_clock.dart';
import '../data/workspace.dart';
import '../domain/booking_schedule.dart';

const _channel = MethodChannel('dev.ermert.mediflow/reminders');

// Preserve existing server-mode identifiers and isolate the local sandbox.
String _key(Site site, int id) =>
    '${serverDemo ? '' : 'demo-'}${site.name}-$id';

Future<void> cancelReminder(Site site, int id) async {
  try {
    await _channel.invokeMethod<void>('cancel', {'key': _key(site, id)});
  } on MissingPluginException {
    // Widget tests and non-mobile hosts do not register the channel.
  }
}

class ReminderButton extends ConsumerWidget {
  const ReminderButton({required this.appointment, super.key});
  final Appointment appointment;

  Future<void> _update(BuildContext context, Site site, bool schedule) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Erinnerung entfernt.';
    try {
      if (schedule) {
        final time = appointment.start.subtract(const Duration(minutes: 15));
        if (!time.isAfter(PracticeTime.now())) {
          throw PlatformException(code: 'past');
        }
        await _channel.invokeMethod<void>('schedule', {
          'key': _key(site, appointment.id),
          'time': time.millisecondsSinceEpoch,
        });
        message =
            'Erinnerung für 15 Minuten vor Beginn geplant. Die Zustellung kann sich verzögern.';
      } else {
        await cancelReminder(site, appointment.id);
      }
    } on PlatformException catch (error) {
      message = switch (error.code) {
        'denied' =>
          'Bitte Benachrichtigungen in den Geräteeinstellungen erlauben.',
        'past' => 'Der Erinnerungszeitpunkt ist bereits vorbei.',
        _ => 'Erinnerung konnte nicht geändert werden.',
      };
    } on MissingPluginException {
      message = 'Erinnerungen sind nur unter Android und iOS verfügbar.';
    }
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final now = ref.watch(bookingNowProvider);
    if (!session.canEdit || !appointment.start.isAfter(now)) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<bool>(
      tooltip: 'Lokale Erinnerung',
      icon: const Icon(Icons.notifications_none),
      onSelected: (schedule) => _update(context, session.site, schedule),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: true,
          enabled:
              appointment.start.difference(PracticeTime.now()) >
              const Duration(minutes: 15),
          child: const Text('15 Minuten vorher erinnern'),
        ),
        const PopupMenuItem(value: false, child: Text('Erinnerung entfernen')),
      ],
    );
  }
}
