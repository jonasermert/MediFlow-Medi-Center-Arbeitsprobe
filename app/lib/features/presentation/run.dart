import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/appointments/reservation_api.dart';
import '../../data/appointments/reservation_sync.dart';
import '../../data/auth/session.dart';
import '../../domain/booking_schedule.dart';
import '../waiting_room/sync.dart';

/// Set the initial role before any widget reads the session.
class _TourSession extends SessionController {
  @override
  Session build() {
    super.build();
    return const Session(Site.center, Role.reception);
  }
}

/// No parent container: the app's file-backed databases and session stay
/// outside the tour. The default databasesProvider owns fresh in-memory files.
ProviderContainer createTourDesk(TourReservations reservations) {
  return ProviderContainer(
    overrides: [
      sessionProvider.overrideWith(_TourSession.new),
      serverModeProvider.overrideWithValue(false),
      ticketApiProvider.overrideWithValue(null),
      reservationApiProvider.overrideWithValue(reservations),
    ],
  );
}

/// Replaces the HTTP boundary only. The regular booking worker and Drift
/// store still handle pending requests, retries and confirmation.
class TourReservations implements ReservationApi {
  TourReservations(DateTime instant)
    : first = _tomorrow(PracticeTime.inBerlin(instant));

  static DateTime _tomorrow(DateTime day) =>
      PracticeTime.at(day.year, day.month, day.day + 1, 9);
  final DateTime first;
  DateTime get replacement => first.add(appointmentSchedule.slotLength);
  final _taken = <String>{};

  @override
  Future<Map<String, Set<String>>> occupied(DateTime day) async => {
    'center': dayKey(day) == dayKey(first) ? {..._taken} : <String>{},
    'north': <String>{},
  };

  @override
  Future<ReservationReply> submit(ReservationRequest request) async {
    if (request.site != 'center' || request.cancel) {
      throw StateError('Unerwartete Aktion im Rundgang');
    }
    _taken.add(request.slot);
    if (request.slot == slotKey(first)) return ReservationReply.conflict;
    if (request.slot == slotKey(replacement)) return ReservationReply.confirmed;
    throw StateError('Unbekannte Zeit im Rundgang');
  }
}
