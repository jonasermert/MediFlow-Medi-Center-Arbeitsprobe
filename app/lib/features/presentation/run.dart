import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/reservation_api.dart';
import '../../data/reservation_sync.dart';
import '../../data/session.dart';
import '../waiting_room/sync.dart';

/// No parent container: the app's file-backed databases and session stay
/// outside the tour. The default databasesProvider owns fresh in-memory files.
ProviderContainer createTourDesk(TourReservations reservations) {
  final desk = ProviderContainer(
    overrides: [
      serverModeProvider.overrideWithValue(false),
      ticketApiProvider.overrideWithValue(null),
      reservationApiProvider.overrideWithValue(reservations),
    ],
  );
  desk.read(sessionProvider.notifier).login(Site.center, Role.reception);
  return desk;
}

/// Replaces the HTTP boundary only. The regular booking worker and Drift
/// store still handle pending requests, retries and confirmation.
class TourReservations implements ReservationApi {
  TourReservations(DateTime today)
    : first = DateTime(today.year, today.month, today.day + 1, 9);
  final DateTime first;
  DateTime get replacement => first.add(const Duration(minutes: 30));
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
