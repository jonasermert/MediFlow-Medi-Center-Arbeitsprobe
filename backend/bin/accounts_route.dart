import 'dart:convert';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

import 'access.dart';
import 'account_change.dart';

class AccountsRoute extends ProtectedRoute {
  AccountsRoute(super.pool) : super(methods: {Method.get, Method.post});

  Response _json(int status, Object data) => Response(
    status,
    headers: Headers.fromMap({
      'cache-control': ['no-store'],
    }),
    body: Body.fromString(jsonEncode(data), mimeType: MimeType.json),
  );

  @override
  Future<Result> authorized(AccountRequest context) async {
    if (context.account.role != 'manager') return Response.forbidden();
    final request = context.request;
    if (request.method == Method.get) {
      final after = request.url.queryParameters['after'] ?? '';
      if (after.length > 32 || after.contains('\x00')) {
        return Response.badRequest();
      }
      // A page must fit within the mobile client's bounded 4 KiB response.
      final rows = await pool.execute(
        pg.Sql.named("""
        SELECT username, role, coalesce(site,'both') AS scope, active, revision
        FROM demo_accounts WHERE username > @after ORDER BY username LIMIT 21
      """),
        parameters: {'after': after},
      );
      return _json(200, {
        'accounts': [for (final row in rows.take(20)) row.toColumnMap()],
        'more': rows.length > 20,
      });
    }
    if (request.mimeType != MimeType.json) return Response(415);
    final length = request.headers.contentLength;
    if (length == null || length > 1024) return Response(413);
    final AccountChange? parsed;
    try {
      parsed = AccountChange.parse(jsonDecode(await request.readAsString()));
    } on FormatException {
      return Response.badRequest();
    }
    if (parsed == null) return Response.badRequest();
    final AccountChange change = parsed;
    if (change.name == context.account.userIdentifier) {
      return _json(409, {'error': 'self'});
    }
    return pool.runTx<Result>((tx) async {
      // Serialize administrative changes, then recheck the actor under lock.
      // Two managers cannot concurrently remove one another's access.
      await tx.execute('SELECT pg_advisory_xact_lock(431512)');
      final actor = await tx.execute(
        pg.Sql.named("""
        SELECT 1 FROM demo_accounts a JOIN demo_sessions s USING(username)
        WHERE s.session_id=CAST(@id AS uuid) AND s.expires_at>now()
          AND a.active AND a.role='manager' FOR SHARE OF a
      """),
        parameters: {'id': context.account.authId},
      );
      if (actor.isEmpty) return Response.unauthorized();
      final fields = {
        'username': change.name,
        'role': change.role,
        'scope': change.scope,
      };
      if (change.password != null) {
        final created = await tx.execute(
          pg.Sql.named("""
          INSERT INTO demo_accounts(username, role, site, password_hash)
          VALUES (@username,@role,NULLIF(@scope,'both'),crypt(@password,gen_salt('bf',11)))
          ON CONFLICT(username) DO NOTHING RETURNING username
        """),
          parameters: {...fields, 'password': change.password},
        );
        if (created.isEmpty) return _json(409, {'error': 'duplicate'});
      } else {
        final changed = await tx.execute(
          pg.Sql.named("""
          UPDATE demo_accounts SET role=@role, site=NULLIF(@scope,'both'),
            active=@active, revision=revision+1
          WHERE username=@username AND revision=@revision
          RETURNING username
        """),
          parameters: {
            ...fields,
            'active': change.active,
            'revision': change.revision,
          },
        );
        if (changed.isEmpty) return _json(409, {'error': 'stale'});
        await tx.execute(
          pg.Sql.named('DELETE FROM demo_sessions WHERE username=@username'),
          parameters: {'username': change.name},
        );
      }
      return _json(200, {'saved': true});
    });
  }
}
