import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/session.dart';
import '../../data/sync/system_status.dart';

class StatusFooter extends StatelessWidget {
  const StatusFooter({super.key, this.enabled = true});
  final bool enabled;

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      icon: const Icon(Icons.monitor_heart_outlined),
      label: const Text('Systemstatus'),
      onPressed: enabled
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SystemStatus()),
            )
          : null,
    ),
  );
}

class SystemStatus extends ConsumerStatefulWidget {
  const SystemStatus({super.key});
  @override
  ConsumerState<SystemStatus> createState() => _SystemStatusState();
}

class _SystemStatusState extends ConsumerState<SystemStatus> {
  late final Timer timer;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    refresh();
  }

  Future<void> refresh() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref.read(historyProvider.notifier).check();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final server = ref.watch(serverModeProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final latest = history.firstOrNull;
    final success = latest?.checks.values.every((v) => v == true) ?? false;
    final green = theme.brightness == Brightness.dark
        ? const Color(0xff6ee7b7)
        : const Color(0xff08704e);
    final accent = success ? green : colors.error;
    final changes = events(history).toList().reversed;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Systemstatus'),
        actions: [
          IconButton(
            tooltip: 'Jetzt prüfen',
            onPressed: busy ? null : refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  server
                      ? 'MediFlow  /  Server-Demo'
                      : 'MediFlow  /  Lokale Demo',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 12),
                if (busy) const LinearProgressIndicator(),
                if (latest != null) ...[
                  Card.filled(
                    color: accent.withValues(alpha: .10),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(
                            success
                                ? Icons.check_circle_outline
                                : Icons.error_outline,
                            color: accent,
                            size: 32,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  success
                                      ? 'Alle Prüfungen erfolgreich'
                                      : 'Betrieb eingeschränkt',
                                  style: theme.textTheme.titleLarge,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Zuletzt geprüft · ${latest.time.toString().split('.').first}',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text('Komponenten', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  for (final component in latest.checks.keys)
                    _Timeline(component, history, green),
                  const SizedBox(height: 10),
                  Text(
                    'Bis zu 90 Prüfungen · neueste rechts. Grau bedeutet „ohne Messwert“. Automatische Prüfung jede Minute bei geöffneter Seite.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  Text('Störungsverlauf', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  if (changes.isEmpty)
                    const Text('Bisher keine Störungen gemessen.'),
                  for (final event in changes)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(event),
                    ),
                  const Divider(height: 36),
                  Text(
                    'Die Messungen gelten für dieses Gerät und die aktuelle Sitzung. Beim Standortwechsel beginnt der Verlauf neu.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline(this.component, this.history, this.green);
  final Component component;
  final List<Sample> history;
  final Color green;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final values = history.map((s) => s.checks[component]).toList();
    final count = values.whereType<bool>().length;
    final good = values.where((v) => v == true).length;
    Color color(bool? value) => switch (value) {
      true => green,
      false => colors.error,
      null => colors.outlineVariant,
    };
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(component.label, style: theme.textTheme.titleMedium),
                Text(
                  switch (values.first) {
                    true => 'Verfügbar',
                    false => 'Gestört',
                    null => 'Unbekannt',
                  },
                  style: TextStyle(
                    color: values.first == null
                        ? colors.onSurfaceVariant
                        : color(values.first),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 30,
              child: Row(
                children: [
                  for (var i = StatusHistory.limit - 1; i >= 0; i--)
                    Expanded(
                      child: FractionallySizedBox(
                        widthFactor: .72,
                        child: ColoredBox(
                          color: color(values.elementAtOrNull(i)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              count == 0
                  ? 'Keine Messwerte'
                  : '$good von $count erfolgreich · ${(100 * good / count).toStringAsFixed(1).replaceFirst('.', ',')} %',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
