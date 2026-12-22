import 'dart:convert';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

import 'access.dart';

class ReservationsRoute extends ProtectedRoute {
  ReservationsRoute(super.pool) : super(methods: {Method.get, Method.post});
  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static final _slot = RegExp(
    r'^[0-9]{4}-[0-9]{2}-[0-9]{2}T(0[89]|1[0-7]):(00|30)$',
  );

  bool _validDay(String value) {
    if (value.length != 10) return false;
    final date = DateTime.tryParse('${value}T00:00:00Z');
    return date != null &&
        date.year > 0 &&
        date.toIso8601String().split('T').first == value;
  }

  Response _json(int status, Object payload) => Response(
    status,
    body: Body.fromString(jsonEncode(payload), mimeType: MimeType.json),
  );

  @override
  Future<Result> authorized(AccountRequest context) async {
    final request = context.request;
    if (request.method == Method.get) {
      final day = request.url.queryParameters['day'];
      if (day == null || !_validDay(day)) return Response.badRequest();
      final rows = await pool.execute(
        pg.Sql.named("""
          SELECT site, slot FROM demo_reservations
          WHERE state='confirmed' AND left(slot,10)=@day
            AND (@scope='both' OR site=@scope) ORDER BY site, slot
        """),
        parameters: {'day': day, 'scope': context.account.scope},
      );
      return _json(200, {
        'day': day,
        'occupied': [for (final row in rows) row.toColumnMap()],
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
    final id = data['id'];
    final site = data['site'];
    final slot = data['slot'];
    final action = data['action'];
    if (id is! String ||
        !_id.hasMatch(id) ||
        (site != 'center' && site != 'north') ||
        slot is! String ||
        !_slot.hasMatch(slot) ||
        !_validDay(slot.substring(0, 10)) ||
        (action != 'reserve' && action != 'cancel')) {
      return Response.badRequest();
    }
    if (!context.account.covers(site)) return Response.forbidden();
    final args = {'id': id, 'site': site, 'slot': slot};
    if (action == 'cancel') {
      // Remember cancellation even if the original request is delayed.
      await pool.execute(
        pg.Sql.named("""
          INSERT INTO demo_reservations(request_id,site,slot,state)
          VALUES (@id,@site,@slot,'cancelled')
          ON CONFLICT(request_id) DO UPDATE SET state='cancelled'
          WHERE demo_reservations.site=EXCLUDED.site AND demo_reservations.slot=EXCLUDED.slot
        """),
        parameters: args,
      );
    } else {
      // The partial unique index arbitrates concurrent claims. Keep rejected
      // request IDs so a late replay cannot claim a subsequently freed slot.
      final inserted = await pool.execute(
        pg.Sql.named("""
          INSERT INTO demo_reservations(request_id,site,slot,state)
          VALUES (@id,@site,@slot,
            CASE WHEN @slot > to_char(current_timestamp AT TIME ZONE 'Europe/Berlin',
              'YYYY-MM-DD"T"HH24:MI') THEN 'confirmed' ELSE 'expired' END)
          ON CONFLICT DO NOTHING RETURNING state
        """),
        parameters: args,
      );
      if (inserted.isEmpty) {
        await pool.execute(
          pg.Sql.named("""
            INSERT INTO demo_reservations(request_id,site,slot,state)
            VALUES (@id,@site,@slot,'conflict') ON CONFLICT DO NOTHING
          """),
          parameters: args,
        );
      }
    }
    final rows = await pool.execute(
      pg.Sql.named("""
        SELECT request_id AS id,site,slot,state FROM demo_reservations
        WHERE request_id=@id AND site=@site AND slot=@slot
      """),
      parameters: args,
    );
    if (rows.isEmpty) return Response(422);
    final row = rows.single.toColumnMap();
    return _json(switch (row['state']) {
      'conflict' || 'expired' => 409,
      _ => 200,
    }, row);
  }
}
