import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/booking_schedule.dart';

/// Refresh even in offline mode, including a dialog left open across a slot.
final bookingNowProvider = Provider.autoDispose<DateTime>((ref) {
  final now = PracticeTime.now();
  final remaining =
      const Duration(minutes: 1) -
      Duration(
        seconds: now.second,
        milliseconds: now.millisecond,
        microseconds: now.microsecond,
      );
  final timer = Timer(remaining, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now;
});
