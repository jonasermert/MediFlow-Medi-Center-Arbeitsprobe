import '../domain/booking_schedule.dart';
import 'demo_http.dart';

export '../domain/booking_schedule.dart' show dayKey, slotKey;

enum ReservationReply { confirmed, conflict, expired, cancelled }

typedef ReservationRequest = ({
  String id,
  String site,
  String slot,
  bool cancel,
});

abstract interface class ReservationApi {
  Future<Map<String, Set<String>>> occupied(DateTime day);
  Future<ReservationReply> submit(ReservationRequest request);
}

class ServerpodReservations implements ReservationApi {
  const ServerpodReservations(this.connection);
  final SessionConnection connection;
  static const _path = '/api/reservations';

  @override
  Future<Map<String, Set<String>>> occupied(DateTime day) async {
    final key = dayKey(day);
    final (_, json) = await connection.request(
      path: _path,
      query: {'day': key},
    );
    final rows = json['occupied'];
    final allowed = appointmentSchedule.slots(day).map(slotKey).toSet();
    final result = {'center': <String>{}, 'north': <String>{}};
    if (json['day'] != key ||
        rows is! List ||
        rows.length > allowed.length * result.length) {
      throw const FormatException('Invalid availability');
    }
    for (final row in rows) {
      if (row case {'site': String site, 'slot': String slot}) {
        if (result.containsKey(site) &&
            allowed.contains(slot) &&
            result[site]!.add(slot)) {
          continue;
        }
      }
      throw const FormatException('Invalid slot');
    }
    return result;
  }

  @override
  Future<ReservationReply> submit(ReservationRequest request) async {
    final (status, json) = await connection.request(
      path: _path,
      payload: {
        'id': request.id,
        'site': request.site,
        'slot': request.slot,
        'action': request.cancel ? 'cancel' : 'reserve',
      },
    );
    if (json['site'] != request.site || json['slot'] != request.slot) {
      throw const FormatException('Mismatched reservation');
    }
    return switch ((status, json['state'], request.cancel)) {
      (200, 'confirmed', false) => ReservationReply.confirmed,
      (200, 'cancelled', _) => ReservationReply.cancelled,
      (409, 'conflict', false) => ReservationReply.conflict,
      (409, 'expired', false) => ReservationReply.expired,
      _ => throw const FormatException('Invalid reservation response'),
    };
  }
}
