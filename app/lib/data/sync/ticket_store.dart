import '../practice.dart';
import 'ticket_api.dart';

typedef TicketRecord = ({
  TicketVersion local,
  bool pending,
  TicketVersion? conflict,
});

extension TicketStore on Practice {
  Future<List<TicketRecord>> ticketRecords() async {
    final rows = await customSelect(
      'SELECT * FROM tickets ORDER BY code',
    ).get();
    return rows
        .map((row) {
          final code = row.read<String>('code');
          final other = row.readNullable<String>('conflict_stage');
          return (
            local: (
              code: code,
              stage: row.read<String>('stage'),
              version: row.read<int>('version'),
            ),
            pending: row.read<int>('pending') != 0,
            conflict: other == null
                ? null
                : (
                    code: code,
                    stage: other,
                    version: row.read<int>('conflict_version'),
                  ),
          );
        })
        .toList(growable: false);
  }

  /// Pulling a snapshot and committing an acknowledgement both re-read the
  /// local ticket under a transaction. User edits can occur during HTTP I/O.
  Future<bool> mergeTickets(
    List<TicketVersion> incoming, {
    TicketVersion? sent,
  }) => transaction(() async {
    final records = await ticketRecords();
    var changed = false;
    for (final remote in incoming) {
      final row = records.singleWhere((t) => t.local.code == remote.code);
      final local = row.local;
      if (sent != null && local.version != sent.version) continue;
      if (local.stage == remote.stage) {
        // Also handles a successful upload whose response was lost.
        if (row.pending || local.version != remote.version) {
          await _saveTicket(remote);
        }
      } else if (sent != null && sent.stage == remote.stage) {
        // A newer local edit (including undo) still needs its own upload.
        await _saveTicket((
          code: local.code,
          stage: local.stage,
          version: remote.version,
        ), pending: true);
      } else if (!row.pending && remote.version >= local.version) {
        await _saveTicket(remote);
        changed = true;
      } else if (remote.version != local.version || row.conflict != null) {
        if (row.conflict != remote) {
          await _saveTicket(local, pending: true, conflict: remote);
          changed = true;
        }
      }
    }
    return changed;
  });

  /// A choice made against an old conflict must not resolve a newer one.
  Future<bool> resolveTicket(TicketRecord shown, {required bool useServer}) =>
      transaction(() async {
        final remote = shown.conflict;
        if (remote == null || !(await ticketRecords()).contains(shown)) {
          return false;
        }
        await _saveTicket((
          code: remote.code,
          stage: useServer ? remote.stage : shown.local.stage,
          version: remote.version,
        ), pending: !useServer);
        return true;
      });

  Future<void> _saveTicket(
    TicketVersion ticket, {
    bool pending = false,
    TicketVersion? conflict,
  }) => customStatement(
    'UPDATE tickets SET stage=?, version=?, pending=?, conflict_stage=?, '
    'conflict_version=? WHERE code=?',
    [
      ticket.stage,
      ticket.version,
      pending ? 1 : 0,
      conflict?.stage,
      conflict?.version,
      ticket.code,
    ],
  );
}
