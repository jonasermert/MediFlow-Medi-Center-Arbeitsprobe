import '../app/lib/data/appointments/reservation_reply.dart';

void main() {
  const id = '00000000000000000000000000000001';
  const other = '00000000000000000000000000000002';
  const site = 'center';
  const slot = '2098-04-04T08:30';
  const accepted = {
    (false, 200, 'confirmed'): ReservationReply.confirmed,
    (false, 200, 'cancelled'): ReservationReply.cancelled,
    (true, 200, 'cancelled'): ReservationReply.cancelled,
    (false, 409, 'conflict'): ReservationReply.conflict,
    (false, 409, 'expired'): ReservationReply.expired,
  };
  final failures = <String, int>{};
  var count = 0;
  for (final cancel in [false, true]) {
    final request = (id: id, site: site, slot: slot, cancel: cancel);
    for (final status in [200, 409, 422]) {
      for (final state in [
        'confirmed',
        'cancelled',
        'expired',
        'conflict',
        'unknown',
      ]) {
        final body = {'id': id, 'site': site, 'slot': slot, 'state': state};
        final cases = <String, Map<String, dynamic>>{
          'original': body,
          'other request': {...body, 'id': other},
          'missing ID': {...body}..remove('id'),
          'wrong site': {...body, 'site': 'north'},
          'wrong slot': {...body, 'slot': '2098-04-04T09:00'},
          'extra field': {...body, 'extra': true},
          'invalid ID type': {...body, 'id': 1},
        };
        for (final entry in cases.entries) {
          count++;
          final expected = entry.key == 'original'
              ? accepted[(cancel, status, state)]
              : null;
          ReservationReply? actual;
          try {
            actual = decodeReservationReply(request, status, entry.value);
          } on FormatException {
            // Only a contract violation counts as rejection.
          }
          if (actual != expected) {
            failures.update(entry.key, (n) => n + 1, ifAbsent: () => 1);
          }
        }
      }
    }
  }
  if (failures.isNotEmpty) throw StateError('B-04 mismatches: $failures');
  print('B-04: $count response cases passed');
}
