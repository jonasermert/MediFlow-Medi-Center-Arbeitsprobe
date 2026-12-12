import 'dart:convert';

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
    if (DateTime.now().millisecondsSinceEpoch >= context.account.expiresAt) {
      return Response.unauthorized();
    }
    return Response.ok(
      headers: Headers.fromMap({
        'cache-control': ['no-store'],
      }),
      body: Body.fromString(jsonEncode(reply), mimeType: MimeType.json),
    );
  }
}
