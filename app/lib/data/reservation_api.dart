import 'demo_http.dart';

/// Both sites use the same local wall clock. No device offset goes on the wire.
String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);
String slotKey(DateTime slot) => slot.toIso8601String().substring(0, 16);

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
  const ServerpodReservations({this.port = 8082});
  final int port;
  static const _path = '/api/reservations';

  @override
  Future<Map<String, Set<String>>> occupied(DateTime day) async {
    final key = dayKey(day);
    final (_, json) = await demoRequest(
      port: port,
      path: _path,
      query: {'day': key},
    );
    final rows = json['occupied'];
    if (json['day'] != key || rows is! List || rows.length > 40) {
      throw const FormatException('Invalid availability');
    }
    final result = {'center': <String>{}, 'north': <String>{}};
    for (final row in rows) {
      if (row case {'site': String site, 'slot': String slot}) {
        if (result.containsKey(site) &&
            slot.startsWith('${key}T') &&
            RegExp(r'^.{11}(0[89]|1[0-7]):(00|30)$').hasMatch(slot) &&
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
    final (status, json) = await demoRequest(
      port: port,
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
