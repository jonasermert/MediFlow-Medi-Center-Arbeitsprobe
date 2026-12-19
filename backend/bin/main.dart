import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/protocol.dart' show Protocol;
import 'package:serverpod/serverpod.dart';

import 'access.dart';
import 'accounts_route.dart';
import 'assistant_route.dart';
import 'handbook.dart';
import 'ollama.dart';
import 'queue_route.dart';
import 'visits_route.dart';
import 'reservations_route.dart';

class WebOnly extends EndpointDispatch {
  @override
  void initializeEndpoints(Server server) {}
}

class SummaryRoute extends ProtectedRoute {
  SummaryRoute(super.pool);
  @override
  bool get allowGuests => true;

  @override
  Future<Result> authorized(AccountRequest context) async {
    final rows = await pool.execute(
      pg.Sql.named("""
        SELECT site, waiting, called, completed FROM queue_summary
        WHERE (@scope='both' OR site=@scope) ORDER BY site
      """),
      parameters: {'scope': context.account.scope},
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
  final pod = Serverpod(
    args,
    Protocol(),
    WebOnly(),
    authenticationHandler: (_, token) => authenticateToken(pool, token),
  );
  pod.webServer.addRoute(HealthRoute(pool), '/api/health');
  pod.webServer.addRoute(AccountsRoute(pool), '/api/accounts');
  pod.webServer.addRoute(LoginRoute(pool), '/api/login');
  pod.webServer.addRoute(SessionRoute(pool), '/api/session');
  pod.webServer.addRoute(SessionRoute(pool, logout: true), '/api/logout');
  pod.webServer.addRoute(SummaryRoute(pool), '/api/summary');
  pod.webServer.addRoute(QueueRoute(pool), '/api/queue');
  pod.webServer.addRoute(ReservationsRoute(pool), '/api/reservations');
  pod.webServer.addRoute(VisitsRoute(pool), '/api/visits');
  final handbook = Handbook.fromJson(
    await File('knowledge/handbook.json').readAsString(),
  );
  final assistant = PracticeAssistant(
    handbook,
    generate: Platform.environment['MEDIFLOW_AI'] == 'true'
        ? Ollama().generate
        : null,
  );
  pod.webServer.addRoute(AssistantRoute(pool, assistant), '/api/assistant');
  await pod.start();
}
