import 'dart:convert';
import 'dart:io';

import '../../bin/handbook.dart';
import 'handbook_edit.dart' as edit;

void require(bool ok) {
  if (!ok) throw StateError('Unexpected publication state');
}

void rejected(void Function() operation) {
  try {
    operation();
  } on StateError {
    return;
  } on FormatException {
    return;
  }
  throw StateError('Expected rejection');
}

void main() {
  final temp = Directory.systemTemp.createTempSync('editions-');
  try {
    File copy(String path) {
      final target = File('${temp.path}/$path');
      target.parent.createSync(recursive: true);
      return File(path).copySync(target.path);
    }

    final history = copy('editorial/versions.json');
    final release = copy('knowledge/handbook.json');
    void run(String command) => edit.run(command.split(' '), temp);
    List<Passage> post() =>
        Handbook.fromJson(release.readAsStringSync())
            .retrieve('Postabholung', site: 'center', manager: false);
    final original = release.readAsStringSync();
    run('draft M-02 redaktion');
    final content = jsonDecode(history.readAsStringSync()) as List;
    content.last['content']['sentences'][0] = 'Die Post geht um 12:45 Uhr.';
    history.writeAsStringSync(edit.encoder.convert(content));
    run('check');
    require(
      release.readAsStringSync() == original && post().single.version == 1,
    );
    rejected(() => run('approve M-02 redaktion'));
    rejected(() => run('draft M-02 team'));
    run('approve M-02 team');
    run('check');
    final approved = post().single;
    require(
      approved.version == 2 && approved.sentences.first.contains('12:45'),
    );
    require(approved.cite(approved.sentences)['version'] == 2);
    require(!release.readAsStringSync().contains('13:30'));
    run('retire M-02 team');
    require(post().isEmpty);
    run('check');
    final stale = original.replaceFirst('"approved"', '"draft"');
    rejected(() => Handbook.fromJson(stale));
    release.writeAsStringSync(original);
    rejected(() => run('check'));
    stdout.writeln(
      'Draft isolation, review, supersession, retirement and integrity passed.',
    );
  } finally {
    temp.deleteSync(recursive: true);
  }
}
