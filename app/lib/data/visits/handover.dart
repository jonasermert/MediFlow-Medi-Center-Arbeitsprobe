import 'dart:convert';
import 'package:drift/drift.dart';
import '../../domain/booking_schedule.dart';
import '../practice.dart';
import 'visits.dart';

typedef ShiftItems = Map<String, List<String>>;

class Handover {
  Handover(QueryRow row)
    : id = row.read('id'),
      created = PracticeTime.fromEpoch(row.read('created')),
      author = row.read('author'),
      note = row.read('note'),
      confirmedBy = row.readNullable<String>('confirmed_by'),
      confirmedAt = row.readNullable<int>('confirmed_at'),
      items = (jsonDecode(row.read<String>('snapshot')) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, List<String>.from(v as List)));
  final int id;
  final DateTime created;
  final String author, note;
  final String? confirmedBy;
  final int? confirmedAt;
  final ShiftItems items;
}

extension ShiftStore on Practice {
  Future<ShiftItems> shiftItems() => transaction(() async {
    final tasks = await customSelect("""
 SELECT tasks.id,tasks.title,staff.name FROM tasks LEFT JOIN staff ON staff.id=tasks.staff_id
 WHERE tasks.done=0 ORDER BY tasks.id
 """).get();
    final reservations = await customSelect("""
 SELECT id,start,booking_state FROM appointments
 WHERE booking_state IN ('pending','cancelling','conflict','expired','offered') ORDER BY start,id
 """).get();
    final tickets = await customSelect(
      "SELECT code,stage,conflict_stage FROM tickets WHERE stage<>'done' OR conflict_stage IS NOT NULL ORDER BY code",
    ).get();
    final visits = await activeVisits();
    final conflicts = await customSelect(
      'SELECT id FROM visits WHERE dirty=2 ORDER BY id',
    ).get();
    String slot(QueryRow r) =>
        'Termin #${r.read<int>("id")} · ${slotKey(PracticeTime.fromEpoch(r.read<int>("start"))).replaceFirst("T", " ")}';
    return <String, List<String>>{
      'Offene Aufgaben': [
        for (final r in tasks)
          '#${r.read<int>("id")} · ${r.read<String>("title")} · ${r.readNullable<String>("name") ?? "nicht zugewiesen"}',
      ],
      'Ausstehende Bestätigungen': [
        for (final r in reservations)
          if ([
            'pending',
            'cancelling',
            'offered',
          ].contains(r.read<String>('booking_state')))
            '${slot(r)} · ${switch (r.read<String>("booking_state")) {
              "pending" => "Buchung",
              "cancelling" => "Absage",
              _ => "Angebot",
            }}',
      ],
      'Laufende Besuche': [
        for (final v in visits)
          '${v.code} · ${v.stage.label} · ${v.area.label}',
        for (final t in tickets)
          if (t.read<String>('stage') != 'done')
            'Beispielticket ${t.read<String>("code")} · ${t.read<String>("stage") == "waiting" ? "wartet" : "aufgerufen"}',
      ],
      'Abgleich und Klärung': [
        for (final r in reservations)
          if (['expired', 'conflict'].contains(r.read<String>('booking_state')))
            '${slot(r)} · ${r.read<String>("booking_state") == "expired" ? "verstrichen" : "belegt"}',
        for (final t in tickets)
          if (t.readNullable<String>('conflict_stage') != null)
            'Ticket ${t.read<String>("code")} · Konflikt',
        for (final v in conflicts)
          'W-${v.read<String>("id").substring(0, 6).toUpperCase()} · Konflikt',
      ],
    };
  });
  Future<List<Handover>> shiftHistory() async => (await customSelect(
    'SELECT * FROM handovers ORDER BY id DESC',
  ).get()).map(Handover.new).toList();
  Future<void> createHandover(String author, String note, ShiftItems preview) =>
      transaction(() async {
        final text = note.trim();
        if (text.length > 500) {
          throw const FormatException('Maximal 500 Zeichen.');
        }
        final snapshot = jsonEncode(await shiftItems());
        if (snapshot != jsonEncode(preview)) {
          throw const FormatException(
            'Daten wurden geändert. Bitte Vorschau prüfen.',
          );
        }
        await customStatement(
          'INSERT INTO handovers(created,author,note,snapshot) VALUES(?,?,?,?)',
          [PracticeTime.now().millisecondsSinceEpoch, author, text, snapshot],
        );
      });
  Future<void> confirmHandover(int id, String actor) async {
    final n = await customUpdate(
      'UPDATE handovers SET confirmed_at=?,confirmed_by=? WHERE id=? AND confirmed_at IS NULL',
      variables: [
        Variable.withInt(PracticeTime.now().millisecondsSinceEpoch),
        Variable.withString(actor),
        Variable.withInt(id),
      ],
    );
    if (n != 1) {
      throw const FormatException('Übergabe fehlt oder ist bereits bestätigt.');
    }
  }
}
