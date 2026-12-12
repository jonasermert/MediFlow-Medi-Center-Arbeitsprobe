import 'dart:convert';
import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';
import 'access.dart';

class VisitsRoute extends ProtectedRoute {
  VisitsRoute(super.pool) : super(methods: {Method.get, Method.post});
  static final _id = RegExp(r'^[a-f0-9]{32}$');
  static const _sites = {'center', 'north'};
  static const _stages = {
    'waiting',
    'called',
    'treating',
    'done',
    'absent',
    'voided',
  };
  Response _json(int status, Object value) => Response(
    status,
    body: Body.fromString(jsonEncode(value), mimeType: MimeType.json),
  );

  @override
  Future<Result> authorized(AccountRequest context) async {
    final request = context.request;
    if (request.method == Method.get) {
      final site = request.url.queryParameters['site'];
      final after = request.url.queryParameters['after'] ?? '';
      if (!_sites.contains(site) || (after.isNotEmpty && !_id.hasMatch(after)))
        return Response.badRequest();
      if (!context.account.covers(site)) return Response.forbidden();
      final rows = await pool.execute(
        pg.Sql.named("""
 SELECT * FROM demo_visits WHERE site=@site AND id>@after ORDER BY id LIMIT 12
 """),
        parameters: {'site': site, 'after': after},
      );
      return _json(200, {
        'site': site,
        'visits': [for (final row in rows) row.toColumnMap()],
      });
    }
    if (request.mimeType != MimeType.json) return Response(415);
    if ((request.headers.contentLength ?? 513) > 512) return Response(413);
    final Object? data;
    try {
      data = jsonDecode(await request.readAsString());
    } on FormatException {
      return Response.badRequest();
    }
    if (data is! Map<String, dynamic> || data.length != 8)
      return Response.badRequest();
    final id = data['id'],
        site = data['site'],
        arrived = data['arrived'],
        calls = data['calls'],
        revision = data['revision'];
    if (id is! String ||
        !_id.hasMatch(id) ||
        !_sites.contains(site) ||
        !_stages.contains(data['stage']) ||
        !{'main', 'side'}.contains(data['area']) ||
        data['priority'] is! bool ||
        arrived is! int ||
        arrived < 1 ||
        arrived > 253402300799999 ||
        revision is! int ||
        revision < 0 ||
        calls is! int ||
        calls < 0 ||
        calls > 1000000)
      return Response.badRequest();
    if (!context.account.covers(site)) return Response.forbidden();

    // The first upload may contain multiple offline actions. Never reopen a closed visit.
    final updated = await pool.execute(
      pg.Sql.named(
        revision == 0
            ? """
 INSERT INTO demo_visits(site,id,arrived,area,stage,priority,calls,revision)
 VALUES(@site,@id,@arrived,@area,@stage,@priority,@calls,1)
 ON CONFLICT DO NOTHING RETURNING *
 """
            : """
 UPDATE demo_visits SET area=@area,stage=@stage,priority=@priority,calls=@calls,revision=revision+1
 WHERE site=@site AND id=@id AND revision=@revision AND arrived=@arrived AND calls<=@calls
 AND (stage='waiting' OR (stage='called' AND @stage IN ('called','treating','done','absent'))
 OR (stage='treating' AND @stage IN ('treating','done')))
 RETURNING *
 """,
      ),
      parameters: revision == 0 ? ({...data}..remove('revision')) : data,
    );
    if (updated.isNotEmpty) return _json(200, updated.single.toColumnMap());
    final current = await pool.execute(
      pg.Sql.named('SELECT * FROM demo_visits WHERE site=@site AND id=@id'),
      parameters: {'site': site, 'id': id},
    );
    if (current.isEmpty) return Response.notFound();
    final row = current.single.toColumnMap();
    final supplied = data;
    final replay = supplied.keys.every(
      (key) => key == 'revision' || supplied[key] == row[key],
    );
    return _json(replay ? 200 : 409, row);
  }
}
