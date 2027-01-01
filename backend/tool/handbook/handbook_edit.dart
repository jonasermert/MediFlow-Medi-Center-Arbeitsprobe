import 'dart:convert';
import 'dart:io';

import '../../bin/handbook.dart';

typedef Row = Map<String, dynamic>;
const encoder = JsonEncoder.withIndent('  ');

String actor(Object? value) {
  if (value is! String || !RegExp(r'^[a-z][a-z0-9-]{1,39}$').hasMatch(value)) {
    throw const FormatException('Use a lowercase editorial alias');
  }
  return value;
}

class Editions {
  Editions(String raw) : entries = (jsonDecode(raw) as List).cast<Row>() {
    snapshot();
  }
  final List<Row> entries;
  Iterable<Row> versions(String id) =>
      entries.where((row) => row['content']['id'] == id);

  /// Fail closed on ambiguous history or missing approval metadata.
  String snapshot() {
    final active = <String, Row>{};
    final versions = <String, int>{};
    final pending = <String>{};
    for (final row in entries) {
      final content = row['content'] as Row;
      final id = content['id'] as String;
      final version = row['version'] as int;
      final state = row['status'];
      final author = actor(row['author']);
      if (version != (versions[id] ?? 0) + 1 ||
          pending.contains(id) ||
          !{'draft', 'approved', 'outdated'}.contains(state) ||
          content.containsKey('status') ||
          content.containsKey('version')) {
        throw FormatException('Invalid version history for $id');
      }
      versions[id] = version;
      final item = {...content, 'version': version, 'status': 'approved'};
      Passage.fromJson(item);
      if (state == 'draft') {
        if (row.containsKey('reviewer'))
          throw FormatException('Draft $id has a reviewer');
        pending.add(id);
        continue;
      }
      if (author == actor(row['reviewer'])) {
        throw FormatException('Separate review required for $id');
      }
      if (state == 'outdated') {
        actor(row['retiredBy']);
        if (active.containsKey(id)) throw FormatException('Stale release $id');
      } else {
        if (active.containsKey(id))
          throw FormatException('Multiple releases for $id');
        active[id] = item;
      }
    }
    final result = '${encoder.convert(active.values.toList())}\n';
    Handbook.fromJson(result);
    return result;
  }

  void change(String action, String id, String alias) {
    final person = actor(alias);
    final rows = versions(id).toList();
    if (rows.isEmpty) throw ArgumentError('Unknown section $id');
    final latest = rows.last;
    final released = rows
        .where((row) => row['status'] == 'approved')
        .firstOrNull;
    void retire() {
      if (released == null) throw StateError('No published version');
      released['status'] = 'outdated';
      released['retiredBy'] = person;
    }

    switch (action) {
      case 'draft':
        if (latest['status'] == 'draft') throw StateError('Existing draft');
        entries.add({
          'version': rows.length + 1,
          'status': 'draft',
          'author': person,
          'content': jsonDecode(jsonEncode(latest['content'])),
        });
      case 'approve':
        if (latest['status'] != 'draft' || latest['author'] == person) {
          throw StateError('Another editor must approve an open draft');
        }
        if (released != null) retire();
        latest['status'] = 'approved';
        latest['reviewer'] = person;
      case 'retire':
        retire();
      default:
        throw ArgumentError('Unknown operation');
    }
    snapshot();
  }
}

void run(List<String> args, Directory directory) {
  final history = File('${directory.path}/editorial/versions.json');
  final output = File('${directory.path}/knowledge/handbook.json');
  final book = Editions(history.readAsStringSync());
  if (book.snapshot() != output.readAsStringSync()) {
    throw StateError('Published text differs from the reviewed history');
  }
  if (args.length == 1 && args.first == 'check') return;
  if (args.length != 3) {
    throw ArgumentError('check | (draft|approve|retire) ID alias');
  }
  book.change(args.first, args[1], args[2]);
  void replace(File file, String text) {
    File('${file.path}.tmp')
      ..writeAsStringSync(text, flush: true)
      ..renameSync(file.path);
  }

  replace(history, '${encoder.convert(book.entries)}\n');
  replace(output, book.snapshot());
}

void main(List<String> args) {
  run(args, Directory.current);
  stdout.writeln('Reviewed handbook and published snapshot agree.');
}
