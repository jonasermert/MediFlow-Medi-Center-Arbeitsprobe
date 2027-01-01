import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/sync/sync_retry.dart';

void main() {
  test('Abgleich begrenzt die Wartezeit und trennt die Kanäle', () {
    final tickets = SyncRetry();
    final bookings = SyncRetry();
    expect(
      [for (var i = 0; i < 8; i++) tickets.next().inSeconds],
      [2, 4, 8, 16, 32, 60, 60, 60],
    );
    expect(bookings.next().inSeconds, 2);
    tickets.reset();
    expect(tickets.next().inSeconds, 2);
    expect(bookings.next().inSeconds, 4);
  });
}
