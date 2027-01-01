import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../practice.dart';
import '../auth/session.dart';
import 'visits.dart';
import '../appointments/reservation_store.dart';
import 'visit_controller.dart';
import '../workspace.dart'
    show appointmentsProvider, appointmentStatusHistoryProvider;

typedef VisitConflict = ({Visit local, Map<String, dynamic> remote});
typedef VisitRequest =
    Future<(int, Map<String, dynamic>)> Function({
      Map<String, String>? query,
      Map<String, Object>? payload,
    });

Map<String, Object> visitPayload(Site site, Visit v) => {
  'site': site.name,
  'id': v.id,
  'stage': v.stage.name,
  'area': v.area.name,
  'arrived': v.arrived.millisecondsSinceEpoch,
  'priority': v.priority,
  'calls': v.calls,
  'revision': v.revision,
};

void _validate(Map<String, dynamic> data, Site site) {
  if (data['site'] != site.name ||
      data['id'] is! String ||
      !RegExp(r'^[a-f0-9]{32}$').hasMatch(data['id']) ||
      data['revision'] is! int ||
      data['revision'] < 1 ||
      data['calls'] is! int ||
      data['priority'] is! bool ||
      data['arrived'] is! int ||
      !VisitArea.values.any((a) => a.name == data['area']) ||
      !VisitStage.values.any((s) => s.name == data['stage'])) {
    throw const FormatException('Ungültiger Besuch');
  }
}

extension VisitExchange on Practice {
  Future<bool> mergeVisit(
    Site site,
    Map<String, dynamic> remote, {
    Visit? accept,
  }) => transaction(() async {
    _validate(remote, site);
    final id = remote['id'] as String;
    final row = await customSelect(
      'SELECT * FROM visits WHERE id=?',
      variables: [Variable.withString(id)],
    ).getSingleOrNull();
    if (row != null) {
      final local = Visit.fromRow(row);
      if (accept != null) {
        if (accept.id != id ||
            accept.version != local.version ||
            !local.conflict) {
          return false;
        }
      } else if (local.dirty ||
          local.conflict ||
          local.revision >= remote['revision']) {
        return false;
      }
      if (local.appointment case final booking?) {
        await updateAppointmentProgress(
          booking,
          VisitStage.values.byName(remote['stage']).progress,
          actor: 'Wartezimmer-Abgleich',
        );
      }
    } else if (accept != null) {
      return false;
    }
    await customStatement(
      """
 INSERT INTO visits(id,arrived,stage,area,priority,calls,revision,dirty) VALUES(?,?,?,?,?,?,?,0)
 ON CONFLICT(id) DO UPDATE SET stage=excluded.stage,area=excluded.area,
 priority=excluded.priority,calls=excluded.calls,revision=excluded.revision,dirty=0,version=version+1
 """,
      [
        id,
        remote['arrived'],
        remote['stage'],
        remote['area'],
        remote['priority'] == true ? 1 : 0,
        remote['calls'],
        remote['revision'],
      ],
    );
    return true;
  });

  Future<List<VisitConflict>> exchangeVisits(
    Site site,
    VisitRequest request,
    void Function() changed,
  ) async {
    final conflicts = <VisitConflict>[];
    final outbox = await customSelect(
      'SELECT * FROM visits WHERE dirty<>0 ORDER BY arrived,id',
    ).get();
    for (final row in outbox) {
      final v = Visit.fromRow(row);
      final (status, data) = await request(payload: visitPayload(site, v));
      _validate(data, site);
      if (data['id'] != v.id || !{200, 409}.contains(status)) {
        throw const FormatException();
      }
      if (status == 409) {
        final n = await customUpdate(
          'UPDATE visits SET dirty=2 WHERE id=? AND version=? AND dirty<>0',
          variables: [Variable.withString(v.id), Variable.withInt(v.version)],
        );
        if (n == 1) {
          conflicts.add((local: v, remote: data));
          if (!v.conflict) changed();
        }
      } else {
        // A later local edit still needs to be sent against the acknowledged revision.
        await customStatement(
          'UPDATE visits SET revision=?,dirty=CASE WHEN version=? THEN 0 ELSE 1 END WHERE id=? AND revision=?',
          [data['revision'], v.version, v.id, v.revision],
        );
        changed();
      }
    }
    var after = '';
    while (true) {
      final (_, page) = await request(
        query: {'site': site.name, 'after': after},
      );
      if (page['site'] != site.name || page['visits'] is! List) {
        throw const FormatException();
      }
      final rows = page['visits'] as List;
      for (final data in rows.cast<Map<String, dynamic>>()) {
        _validate(data, site);
        if (after.compareTo(data['id']) >= 0) throw const FormatException();
        after = data['id'];
        if (await mergeVisit(site, data)) changed();
      }
      if (rows.length < 12) break;
    }
    return conflicts;
  }
}

void _refresh(Ref ref) {
  if (!ref.mounted) return;
  ref.invalidate(visitsProvider);
  ref.invalidate(appointmentsProvider);
  ref.invalidate(appointmentStatusHistoryProvider);
}

final visitSyncProvider = FutureProvider.autoDispose<List<VisitConflict>>((
  ref,
) async {
  final session = ref.watch(sessionProvider);
  final connection = session.grant?.connection;
  if (!session.canEdit || connection == null) return [];
  final db = ref.watch(databaseProvider);
  var changed = false;
  try {
    return await db.exchangeVisits(session.site, ({query, payload}) {
      if (!ref.mounted || !session.canEdit) {
        throw const FormatException('Sitzung beendet');
      }
      return connection.request(
        path: '/api/visits',
        query: query,
        payload: payload,
      );
    }, () => changed = true);
  } finally {
    if (ref.mounted) {
      if (changed) _refresh(ref);
      final timer = Timer(const Duration(seconds: 8), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
    }
  }
}, retry: (_, _) => null);

final acceptVisitProvider = Provider((ref) {
  final session = ref.watch(sessionProvider);
  return (VisitConflict conflict) async {
    if (!ref.mounted || !session.canEdit) return;
    final applied = await ref
        .read(databaseProvider)
        .mergeVisit(session.site, conflict.remote, accept: conflict.local);
    if (!ref.mounted) return;
    if (applied) _refresh(ref);
    ref.invalidate(visitSyncProvider);
  };
});
