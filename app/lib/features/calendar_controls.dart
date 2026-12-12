import 'package:material_ui/material_ui.dart';

String _digits(int number) => number.toString().padLeft(2, '0');
String bookingDate(DateTime day) =>
    '${_digits(day.day)}.${_digits(day.month)}.${day.year}';
String bookingTime(DateTime slot) =>
    '${_digits(slot.hour)}:${_digits(slot.minute)}';

String spokenDay(DateTime day) {
  const weekdays = [
    'Montag',
    'Dienstag',
    'Mittwoch',
    'Donnerstag',
    'Freitag',
    'Samstag',
    'Sonntag',
  ];
  const months = [
    'Januar',
    'Februar',
    'März',
    'April',
    'Mai',
    'Juni',
    'Juli',
    'August',
    'September',
    'Oktober',
    'November',
    'Dezember',
  ];
  return '${weekdays[day.weekday - 1]}, ${day.day}. ${months[day.month - 1]} ${day.year}';
}

/// Navigation keeps the same three controls when the date changes.
class CalendarDayNavigation extends StatefulWidget {
  const CalendarDayNavigation({
    super.key,
    required this.day,
    required this.previous,
    required this.next,
    required this.onChange,
    required this.onPick,
  });

  final DateTime day, previous, next;
  final ValueChanged<DateTime> onChange;
  final Future<void> Function(DateTime) onPick;

  @override
  State<CalendarDayNavigation> createState() => _DayNavigationState();
}

class _DayNavigationState extends State<CalendarDayNavigation> {
  final _picker = FocusNode(debugLabel: 'Kalendertag');

  @override
  void dispose() {
    _picker.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    await widget.onPick(widget.day);
    if (mounted) _picker.requestFocus();
  }

  Widget _arrow(String action, IconData icon, DateTime target) => IconButton(
    tooltip: action,
    onPressed: () => widget.onChange(target),
    icon: Icon(icon, semanticLabel: spokenDay(target)),
  );

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    policy: WidgetOrderTraversalPolicy(),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          _arrow('Vorheriger Tag', Icons.chevron_left, widget.previous),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: OutlinedButton(
                focusNode: _picker,
                onPressed: _pick,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 10,
                  ),
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    if (MediaQuery.sizeOf(context).width >= 380 &&
                        MediaQuery.textScalerOf(context).scale(14) < 21)
                      const Icon(Icons.calendar_today_outlined),
                    Text(
                      bookingDate(widget.day),
                      textAlign: TextAlign.center,
                      semanticsLabel:
                          'Datum auswählen, ${spokenDay(widget.day)}',
                    ),
                  ],
                ),
              ),
            ),
          ),
          _arrow('Nächster Tag', Icons.chevron_right, widget.next),
        ],
      ),
    ),
  );
}

class BookingTimes extends StatelessWidget {
  const BookingTimes({
    super.key,
    required this.day,
    required this.slots,
    required this.selected,
    required this.durationMinutes,
    required this.stepMinutes,
    required this.checking,
    required this.onSelect,
    this.site,
    this.provisional = false,
  });

  final DateTime day;
  final List<DateTime> slots;
  final DateTime? selected;
  final String? site;
  final int durationMinutes, stepMinutes;
  final bool checking, provisional;
  final ValueChanged<DateTime> onSelect;

  String _label(DateTime slot) {
    final end = slot.add(Duration(minutes: durationMinutes));
    final state = checking
        ? 'Wird geprüft'
        : provisional
        ? 'Vorläufig frei'
        : 'Frei';
    return [
      state,
      ?site,
      spokenDay(slot),
      '${bookingTime(slot)} bis ${bookingTime(end)} Uhr',
      '$durationMinutes Minuten',
      'Nürnberger Zeit',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final count = slots.length == 1
        ? 'eine freie Startzeit'
        : '${slots.length} freie Startzeiten';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            'Freie Startzeiten · $stepMinutes-Minuten-Raster · Europe/Berlin',
            semanticsLabel: checking
                ? 'Verfügbarkeit wird geprüft'
                : '${spokenDay(day)}, ${provisional ? "vorläufig " : ""}$count, je $durationMinutes Minuten',
          ),
        ),
        const SizedBox(height: 8),
        FocusTraversalGroup(
          policy: WidgetOrderTraversalPolicy(),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final slot in slots)
                ChoiceChip(
                  key: ValueKey(slot.millisecondsSinceEpoch),
                  label: Text(bookingTime(slot), semanticsLabel: _label(slot)),
                  selected: selected == slot,
                  onSelected: checking ? null : (_) => onSelect(slot),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
