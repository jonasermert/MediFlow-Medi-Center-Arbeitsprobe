import 'package:clock/clock.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Booking inputs are instants. Only a date picker supplies calendar fields.
abstract final class PracticeTime {
  static final _location = _load();

  static tz.Location _load() {
    tzdata.initializeTimeZones();
    return tz.getLocation('Europe/Berlin');
  }

  static DateTime inBerlin(DateTime instant) =>
      tz.TZDateTime.from(instant, _location);

  static DateTime fromEpoch(int milliseconds) =>
      tz.TZDateTime.fromMillisecondsSinceEpoch(_location, milliseconds);

  static DateTime now() => inBerlin(clock.now());

  static DateTime at(
    int year,
    int month,
    int day, [
    int hour = 0,
    int minute = 0,
  ]) => tz.TZDateTime(_location, year, month, day, hour, minute);

  /// The picker returns a device-local date. Keep the chosen calendar fields.
  static DateTime fromPicker(DateTime date) =>
      at(date.year, date.month, date.day);

  /// Adjacent local midnights can be 23, 24 or 25 hours apart.
  static DateTime midnight(DateTime instant, {int offset = 0}) {
    final day = inBerlin(instant);
    return at(day.year, day.month, day.day + offset);
  }
}

// The server contract uses Nürnberg wall time without a device offset.
String dayKey(DateTime instant) =>
    PracticeTime.inBerlin(instant).toIso8601String().substring(0, 10);
String slotKey(DateTime instant) =>
    PracticeTime.inBerlin(instant).toIso8601String().substring(0, 16);

class OpeningHours {
  const OpeningHours(this.startMinute, this.endMinute)
    : assert(startMinute >= 0),
      assert(startMinute < endMinute),
      assert(endMinute <= 24 * 60);

  final int startMinute;
  final int endMinute;
}

/// Server reservations use one slot per site. The local team calendar also
/// offers a double slot per staff member. Both use the same practice clock.
const appointmentSchedule = BookingSchedule(
  hours: OpeningHours(8 * 60, 18 * 60),
  slotLength: Duration(minutes: 30),
  allowDoubleSlot: true,
);

class BookingSchedule {
  const BookingSchedule({
    required this.hours,
    required this.slotLength,
    this.closedDates = const {},
    this.allowDoubleSlot = false,
  });

  final OpeningHours hours;
  final Duration slotLength;
  final Set<String> closedDates;
  final bool allowDoubleSlot;
  List<int> get durations => [_step, if (allowDoubleSlot) 2 * _step];

  int get _step {
    final minutes = slotLength.inMinutes;
    if (minutes < 1 || Duration(minutes: minutes) != slotLength) {
      throw ArgumentError.value(slotLength, 'slotLength');
    }
    return minutes;
  }

  Iterable<DateTime> slots(DateTime instant, {int? durationMinutes}) sync* {
    final day = PracticeTime.inBerlin(instant);
    if (closedDates.contains(dayKey(day))) return;
    final step = _step;
    final length = durationMinutes ?? step;
    if (!durations.contains(length)) return;
    for (var m = hours.startMinute; m + length <= hours.endMinute; m += step) {
      yield PracticeTime.at(day.year, day.month, day.day, m ~/ 60, m % 60);
    }
  }

  Iterable<DateTime> available(
    DateTime day,
    DateTime now,
    Set<String> occupied,
  ) => slots(
    day,
  ).where((slot) => slot.isAfter(now) && !occupied.contains(slotKey(slot)));

  bool fits(DateTime start, int durationMinutes) => slots(
    start,
    durationMinutes: durationMinutes,
  ).any((slot) => slot.isAtSameMomentAs(start));
}
