import 'dart:convert';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

import 'access.dart';

class QueueRoute extends ProtectedRoute {
  QueueRoute(super.pool) : super(methods: {Method.get, Method.post});
  static const sites = {'center', 'north'};
  static const codes = {'A12', 'A13', 'B04'};
  static const stages = {'waiting', 'called', 'done'};

  Response _json(int status, Object payload) => Response(
    status,
    body: Body.fromString(jsonEncode(payload), mimeType: MimeType.json),
  );

  @override
  Future<Result> authorized(AccountRequest context) async {
    final request = context.request;
    if (request.method == Method.get) {
      final site = request.url.queryParameters['site'];
      if (!sites.contains(site)) return Response.badRequest();
      if (!context.account.covers(site)) return Response.forbidden();
      final rows = await pool.execute(
        pg.Sql.named(
          'SELECT code, stage, version FROM demo_tickets WHERE site=@site ORDER BY code',
        ),
        parameters: {'site': site},
      );
      return _json(200, {
        'site': site,
        'tickets': [for (final row in rows) row.toColumnMap()],
      });
    }

    if (request.mimeType != MimeType.json) return Response(415);
    final length = request.headers.contentLength;
    if (length == null || length > 512) return Response(413);
    final Object? data;
    try {
      data = jsonDecode(await request.readAsString());
    } on FormatException {
      return Response.badRequest();
    }
    if (data is! Map<String, dynamic> || data.length != 4) {
      return Response.badRequest();
    }
    final version = data['version'];
    if (!sites.contains(data['site']) ||
        !codes.contains(data['code']) ||
        !stages.contains(data['stage']) ||
        version is! int ||
        version < 0) {
      return Response.badRequest();
    }

    if (!context.account.covers(data['site'])) return Response.forbidden();

    // One conditional write decides which device owns this revision.
    final updated = await pool.execute(
      pg.Sql.named('''
        UPDATE demo_tickets SET stage=@stage, version=version+1
        WHERE site=@site AND code=@code AND version=@version AND stage<>@stage
        RETURNING site, code, stage, version
      '''),
      parameters: data,
    );
    if (updated.isNotEmpty) return _json(200, updated.single.toColumnMap());

    // A replay after a lost response must not increment the version again.
    final current = await pool.execute(
      pg.Sql.named('''
        SELECT site, code, stage, version FROM demo_tickets
        WHERE site=@site AND code=@code
      '''),
      parameters: {'site': data['site'], 'code': data['code']},
    );
    if (current.isEmpty) return Response.notFound();
    final row = current.single.toColumnMap();
    return _json(row['stage'] == data['stage'] ? 200 : 409, row);
  }
}
