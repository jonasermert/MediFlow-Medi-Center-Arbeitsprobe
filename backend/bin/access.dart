import 'dart:convert';
import 'dart:math';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

class Account extends AuthenticationInfo {
  Account(Map<String, dynamic> row)
    : role = row['role'] as String,
      site = row['site'] as String?,
      expiresAt = row['expires_at'] as int,
      super(row['username'] as String, {
        Scope(row['role'] as String),
      }, authId: row['session_id'] as String);

  final String role;
  final String? site;
  final int expiresAt;

  bool get canEdit => role == 'reception' || role == 'manager';
  bool covers(Object? target) => role == 'manager' || target == site;
  String get scope => role == 'manager' ? 'both' : site!;

  Map<String, Object> get profile => {
    'username': userIdentifier,
    'role': role,
    'sites': role == 'manager' ? ['center', 'north'] : [site!],
    'expiresAt': expiresAt,
  };
}

Response _json(Object body) => Response.ok(
  headers: Headers.fromMap({
    'cache-control': ['no-store'],
  }),
  body: Body.fromString(jsonEncode(body), mimeType: MimeType.json),
);

Future<Account?> authenticateToken(pg.Pool pool, String token) async {
  if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) return null;
  final rows = await pool.execute(
    pg.Sql.named("""
      SELECT a.username, a.role, a.site, s.session_id::text AS session_id,
             floor(extract(epoch FROM s.expires_at) * 1000)::bigint AS expires_at
      FROM demo_sessions s JOIN demo_accounts a USING(username)
      WHERE a.active AND s.token_hash=digest(@token,'sha256') AND s.expires_at > now()
    """),
    parameters: {'token': token},
  );
  return rows.isEmpty ? null : Account(rows.single.toColumnMap());
}

/// All application routes except login enter through the same gate.
abstract class ProtectedRoute extends Route {
  ProtectedRoute(this.pool, {super.methods});

  final pg.Pool pool;
  bool get allowGuests => false;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final account = session.authenticated;
    if (account is! Account) return Response.unauthorized();
    if (!allowGuests && !account.canEdit) return Response.forbidden();
    return authorized(AccountRequest(account, request));
  }

  Future<Result> authorized(AccountRequest context);
}

class AccountRequest {
  AccountRequest(this.account, this.request);
  final Account account;
  final Request request;
}

class LoginRoute extends Route {
  LoginRoute(this.pool) : super(methods: {Method.post});
  final pg.Pool pool;
  final _random = Random.secure();

  @override
  Future<Result> handleCall(Session session, Request request) async {
    if (request.mimeType != MimeType.json) return Response(415);
    final length = request.headers.contentLength;
    if (length == null || length > 512) return Response(413);
    final Object? data;
    try {
      data = jsonDecode(await request.readAsString());
    } on FormatException {
      return Response.badRequest();
    }
    if (data is! Map<String, dynamic> || data.length != 2) {
      return Response.badRequest();
    }
    final name = data['username'];
    final password = data['password'];
    if (name is! String ||
        password is! String ||
        name.length > 50 ||
        password.isEmpty ||
        utf8.encode(password).length > 72 ||
        name.contains('\x00') ||
        password.contains('\x00')) {
      return Response.badRequest();
    }
    final token = List.generate(
      32,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await pool.execute('DELETE FROM demo_sessions WHERE expires_at <= now()');
    final rows = await pool.execute(
      pg.Sql.named("""
        INSERT INTO demo_sessions(token_hash,username)
          SELECT digest(@token,'sha256'),username FROM demo_accounts
          WHERE username=@name AND active AND password_hash=crypt(@password,password_hash)
          FOR SHARE
        RETURNING username
      """),
      parameters: {'name': name, 'password': password, 'token': token},
    );
    if (rows.isEmpty) return Response.unauthorized();
    final account = await authenticateToken(pool, token);
    if (account == null) return Response.unauthorized();
    return _json({...account.profile, 'token': token});
  }
}

class SessionRoute extends ProtectedRoute {
  SessionRoute(pg.Pool pool, {this.logout = false})
    : super(pool, methods: {logout ? Method.post : Method.get});
  final bool logout;

  @override
  bool get allowGuests => true;

  @override
  Future<Result> authorized(AccountRequest context) async {
    if (!logout) return _json(context.account.profile);
    await pool.execute(
      pg.Sql.named(
        'DELETE FROM demo_sessions WHERE session_id=CAST(@id AS uuid)',
      ),
      parameters: {'id': context.account.authId},
    );
    return _json({'signedOut': true});
  }
}

/// Only the loopback demo's reachability is exposed before sign-in.
class HealthRoute extends Route {
  HealthRoute(this.pool) : super(methods: {Method.get});
  final pg.Pool pool;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    try {
      await pool.execute('SELECT 1').timeout(const Duration(seconds: 2));
      return _json({'service': 'mediflow', 'database': true});
    } catch (_) {
      return _json({'service': 'mediflow', 'database': false});
    }
  }
}
