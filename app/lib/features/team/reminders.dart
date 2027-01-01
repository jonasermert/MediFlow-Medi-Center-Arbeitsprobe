import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/appointments/booking_clock.dart';
import '../../data/workspace.dart';
import '../../domain/booking_schedule.dart';

const _channel = MethodChannel('dev.ermert.mediflow/reminders');

// Preserve existing server-mode identifiers and isolate the local sandbox.
String _key(Site site, int id) =>
    '${serverDemo ? '' : 'demo-'}${site.name}-$id';

class ReminderStatus {
  const ReminderStatus({
    this.available = false,
    this.permissionGranted = false,
    this.scheduled = false,
    this.problem,
  });

  factory ReminderStatus.fromMap(Map<String, dynamic> data) {
    return ReminderStatus(
      available: data['available'] == true,
      permissionGranted: data['permissionGranted'] == true,
      scheduled: data['scheduled'] == true,
      problem: data['problem'] is String ? data['problem'] as String : null,
    );
  }

  final bool available;
  final bool permissionGranted;
  final bool scheduled;
  final String? problem;

  bool get needsAttention =>
      problem != 'loading' &&
      (!available || !permissionGranted || problem != null);

  String get label {
    if (problem == 'loading') return 'Erinnerungsstatus wird geladen.';
    if (problem == 'unavailable') {
      return 'Erinnerungen sind nur unter Android und iOS verfügbar.';
    }
    if (!available) return 'Erinnerungsstatus konnte nicht geladen werden.';
    if (!permissionGranted) {
      return 'Benachrichtigungen sind in den Geräteeinstellungen blockiert.';
    }
    return switch (problem) {
      'schedule' => 'Erinnerung konnte nicht geplant werden.',
      'delivery' => 'Erinnerung konnte nicht zugestellt werden.',
      'expired' => 'Der Erinnerungszeitpunkt ist verstrichen.',
      'status' => 'Erinnerungsstatus konnte nicht geladen werden.',
      _ when problem != null => 'Ein Erinnerungsproblem wurde festgestellt.',
      _ => scheduled ? 'Erinnerung geplant.' : 'Keine Erinnerung geplant.',
    };
  }

  IconData get icon => needsAttention
      ? Icons.notifications_off_outlined
      : scheduled
      ? Icons.notifications_active_outlined
      : Icons.notifications_none;
}

Future<ReminderStatus> _readReminderStatus(Site site, int id) async {
  try {
    final data = await _channel.invokeMapMethod<String, dynamic>('status', {
      'key': _key(site, id),
    });
    if (data == null) {
      return const ReminderStatus(problem: 'status');
    }
    return ReminderStatus.fromMap(data);
  } on MissingPluginException {
    return const ReminderStatus(problem: 'unavailable');
  } on PlatformException {
    return const ReminderStatus(problem: 'status');
  }
}

Future<void> cancelReminder(Site site, int id) async {
  try {
    await _channel.invokeMethod<void>('cancel', {'key': _key(site, id)});
  } on MissingPluginException {
    // Widget tests and non-mobile hosts do not register the channel.
  }
}

class ReminderButton extends ConsumerStatefulWidget {
  const ReminderButton({required this.appointment, super.key});
  final Appointment appointment;

  @override
  ConsumerState<ReminderButton> createState() => _ReminderButtonState();
}

class _ReminderButtonState extends ConsumerState<ReminderButton>
    with WidgetsBindingObserver {
  ReminderStatus _status = const ReminderStatus(problem: 'loading');
  String? _statusKey;
  int _statusRequest = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant ReminderButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appointment.id != widget.appointment.id) _refreshStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshStatus({Site? site, int? id}) async {
    if (!mounted) return;
    final activeSite = site ?? ref.read(sessionProvider).site;
    final appointmentId = id ?? widget.appointment.id;
    final key = _key(activeSite, appointmentId);
    _statusKey = key;
    final request = ++_statusRequest;
    final status = await _readReminderStatus(activeSite, appointmentId);
    if (!mounted || _statusKey != key || _statusRequest != request) return;
    setState(() => _status = status);
  }

  Future<void> _update(BuildContext context, Site site, bool schedule) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Erinnerung entfernt.';
    try {
      if (schedule) {
        final time = widget.appointment.start.subtract(
          const Duration(minutes: 15),
        );
        if (!time.isAfter(PracticeTime.now())) {
          throw PlatformException(code: 'past');
        }
        await _channel.invokeMethod<void>('schedule', {
          'key': _key(site, widget.appointment.id),
          'time': time.millisecondsSinceEpoch,
        });
        message =
            'Erinnerung für 15 Minuten vor Beginn geplant. Die Zustellung kann sich verzögern.';
      } else {
        await cancelReminder(site, widget.appointment.id);
      }
    } on PlatformException catch (error) {
      message = switch (error.code) {
        'denied' =>
          'Bitte Benachrichtigungen in den Geräteeinstellungen erlauben.',
        'past' => 'Der Erinnerungszeitpunkt ist bereits vorbei.',
        'schedule' ||
        'storage' => 'Erinnerung konnte auf diesem Gerät nicht geplant werden.',
        _ => 'Erinnerung konnte nicht geändert werden.',
      };
    } on MissingPluginException {
      message = 'Erinnerungen sind nur unter Android und iOS verfügbar.';
    }
    await _refreshStatus(site: site, id: widget.appointment.id);
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final statusKey = _key(session.site, widget.appointment.id);
    if (_statusKey != statusKey) {
      _status = const ReminderStatus(problem: 'loading');
      _refreshStatus(site: session.site, id: widget.appointment.id);
    }
    final now = ref.watch(bookingNowProvider);
    if (!session.canEdit || !widget.appointment.start.isAfter(now)) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<bool>(
      tooltip: 'Lokale Erinnerung',
      icon: Icon(_status.icon, semanticLabel: _status.label),
      onSelected: (schedule) => _update(context, session.site, schedule),
      itemBuilder: (_) => [
        PopupMenuItem<bool>(enabled: false, child: Text(_status.label)),
        PopupMenuItem(
          value: true,
          enabled:
              widget.appointment.start.difference(PracticeTime.now()) >
              const Duration(minutes: 15),
          child: const Text('15 Minuten vorher erinnern'),
        ),
        const PopupMenuItem(value: false, child: Text('Erinnerung entfernen')),
      ],
    );
  }
}
