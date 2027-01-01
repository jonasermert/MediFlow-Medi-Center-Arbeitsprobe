import 'package:material_ui/material_ui.dart';

import '../../data/workspace.dart';
import '../../domain/booking_schedule.dart';

const _weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

String _date(DateTime day) => '${day.day}.${day.month}.';
String _label(int count) => count == 1 ? '1 Termin' : '$count Termine';

class AppointmentChart extends StatelessWidget {
  const AppointmentChart({super.key, required this.today, required this.items});

  final DateTime today;
  final List<Appointment> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = List.generate(
      7,
      (i) => PracticeTime.midnight(today, offset: i),
    );
    final counts = <DateTime, int>{for (final day in days) day: 0};
    for (final item in items) {
      if (!item.status.scheduled) continue;
      final day = PracticeTime.midnight(item.start);
      if (counts.containsKey(day)) counts[day] = counts[day]! + 1;
    }
    final total = counts.values.fold(0, (a, b) => a + b);
    final peak = counts.values.fold(1, (a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_label(total)} · ${_date(days.first)} – ${_date(days.last)}',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (total == 0)
          const Text('In den nächsten sieben Tagen ist noch nichts gebucht.')
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final scaled = MediaQuery.textScalerOf(context).scale(14);
              final compact = constraints.maxWidth / 7 < scaled * 2.4;
              final columns = [
                for (final day in days)
                  _DayBar(
                    day: day,
                    count: counts[day]!,
                    peak: peak,
                    today: day == days.first,
                    horizontal: compact,
                  ),
              ];
              if (compact) return Column(children: columns);
              return Row(
                children: [
                  for (final column in columns) Expanded(child: column),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.count,
    required this.peak,
    required this.today,
    required this.horizontal,
  });

  final DateTime day;
  final int count;
  final int peak;
  final bool today;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = _weekdays[day.weekday - 1];
    final track = Container(
      height: horizontal ? 10 : 74,
      width: horizontal ? null : 17,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.bottomLeft,
        heightFactor: horizontal ? 1 : count / peak,
        widthFactor: horizontal ? count / peak : 1,
        child: ColoredBox(color: today ? colors.primary : colors.secondary),
      ),
    );
    final dayLabel = Text(
      label,
      style: TextStyle(
        fontWeight: today ? FontWeight.bold : FontWeight.normal,
        color: today ? colors.primary : colors.onSurface,
      ),
    );
    final value = Text(
      '$count',
      style: const TextStyle(fontWeight: FontWeight.w600),
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '${today ? 'Heute' : label}, ${_date(day)} ${_label(count)}',
      child: horizontal
          ? Row(
              children: [
                dayLabel,
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: track,
                  ),
                ),
                value,
              ],
            )
          : Column(
              children: [
                value,
                const SizedBox(height: 5),
                track,
                const SizedBox(height: 5),
                dayLabel,
              ],
            ),
    );
  }
}

class TaskChart extends StatelessWidget {
  const TaskChart({super.key, required this.items});

  final List<PracticeTask> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('Noch keine Aufgaben angelegt.');
    final open = items.where((task) => !task.done);
    final pending = open.length;
    final unassigned = open.where((task) => task.staffId == null).length;
    final done = items.length - pending;
    final fraction = done / items.length;
    final theme = Theme.of(context);
    return Wrap(
      spacing: 18,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          label: '${(fraction * 100).round()} Prozent erledigt',
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.all(5),
                  child: CircularProgressIndicator(
                    value: fraction,
                    strokeWidth: 9,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${(fraction * 100).round()} %',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$pending offen', style: theme.textTheme.titleMedium),
            Text('$done erledigt'),
            if (unassigned > 0) Text('$unassigned offen ohne Zuweisung'),
          ],
        ),
      ],
    );
  }
}
