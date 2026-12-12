import 'dart:convert';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

import 'access.dart';
import 'handbook.dart';

class AssistantRoute extends ProtectedRoute {
  AssistantRoute(super.pool, this.assistant) : super(methods: {Method.post});
  final PracticeAssistant assistant;

  @override
  Future<Result> authorized(AccountRequest context) async {
    final request = context.request;
    if (request.mimeType != MimeType.json) return Response(415);
    final length = request.headers.contentLength;
    if (length == null || length > 1024) return Response(413);
    final Object? data;
    try {
      data = jsonDecode(await request.readAsString());
    } on FormatException {
      return Response.badRequest();
    }
    if (data is! Map<String, dynamic> || data.length != 2) {
      return Response.badRequest();
    }
    final site = data['site'];
    final text = data['question'];
    if (site is! String ||
        !{'center', 'north'}.contains(site) ||
        text is! String ||
        text.trim().isEmpty ||
        text.length > 240) {
      return Response.badRequest();
    }
    if (!context.account.covers(site)) return Response.forbidden();
    final reply = await assistant.ask(
      text.trim(),
      site: site,
      manager: context.account.role == 'manager',
    );
    // A cold model can take seconds. A logout or permission change during
    // generation must invalidate the result before it leaves the server.
    final active = await pool.execute(
      pg.Sql.named("""
        SELECT 1 FROM demo_sessions s JOIN demo_accounts a USING(username)
        WHERE s.session_id=CAST(@id AS uuid) AND s.expires_at > now()
          AND a.active AND a.role=@role AND coalesce(a.site, 'both')=@scope
      """),
      parameters: {
        'id': context.account.authId,
        'role': context.account.role,
        'scope': context.account.scope,
      },
    );
    if (active.isEmpty) return Response.unauthorized();
    return Response.ok(
      headers: Headers.fromMap({
        'cache-control': ['no-store'],
      }),
      body: Body.fromString(jsonEncode(reply), mimeType: MimeType.json),
    );
  }
}
