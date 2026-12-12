import 'dart:convert';
import 'dart:io' show Platform;

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/protocol.dart' show Protocol;
import 'package:serverpod/serverpod.dart';

import 'queue_route.dart';
import 'reservations_route.dart';

class WebOnly extends EndpointDispatch {
  @override
  void initializeEndpoints(Server server) {}
}

class SummaryRoute extends Route {
  SummaryRoute(this.pool);
  final pg.Pool pool;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final rows = await pool.execute(
      'SELECT site, waiting, called, completed FROM queue_summary ORDER BY site',
    );
    return Response.ok(
      body: Body.fromString(
        jsonEncode({
          'source': 'synthetic',
          'sites': [for (final row in rows) row.toColumnMap()],
        }),
        mimeType: MimeType.json,
      ),
    );
  }
}

Future<void> main(List<String> args) async {
  final password = Platform.environment['DEMO_READER_PASSWORD'];
  if (password == null || password.isEmpty) {
    throw StateError('Set DEMO_READER_PASSWORD before starting the demo.');
  }
  final pool = pg.Pool.withEndpoints([
    pg.Endpoint(
      host: 'db',
      database: 'mediflow',
      username: 'queue_sync',
      password: password,
    ),
  ], settings: pg.PoolSettings(sslMode: pg.SslMode.disable));
  final pod = Serverpod(args, Protocol(), WebOnly());
  pod.webServer.addRoute(SummaryRoute(pool), '/api/summary');
  pod.webServer.addRoute(QueueRoute(pool), '/api/queue');
  pod.webServer.addRoute(ReservationsRoute(pool), '/api/reservations');
  await pod.start();
}
