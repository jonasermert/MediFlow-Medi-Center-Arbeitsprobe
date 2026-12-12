import 'dart:convert';
import 'dart:io';

const baseline = '2cba05a5a29705b273b06ed8493edd7e6e3634ca';

String git(List<String> args) {
  final r = Process.runSync('git', args);
  if (r.exitCode != 0) throw StateError(r.stderr.toString());
  return (r.stdout as String).trim();
}

void main(List<String> args) {
  if (git(['rev-parse', '--is-shallow-repository']) == 'true') {
    throw StateError('A full git checkout is required.');
  }
  final ref = args.isEmpty ? baseline : args.single;
  final sha = git([
    'rev-parse',
    '--verify',
    '--end-of-options',
    '$ref^{commit}',
  ]);
  const fmt = '--format=%H%x09%ct';
  final commits = git(['log', '--first-parent', '--reverse', fmt, sha])
      .split('\n');
  final flutter = git([
    'log',
    '--reverse',
    '--diff-filter=A',
    fmt,
    sha,
    '--',
    'app/lib/main.dart',
  ]).split('\n').first;
  int time(String row) => int.parse(row.split('\t').last);
  final start = time(commits.first);
  final end = time(commits.last);
  final firstApp = time(flutter);
  if (end < firstApp || firstApp < start)
    throw StateError('Inconsistent commit timestamps.');
  final stats = {
    'start': commits.first.split('\t').first,
    'firstApp': flutter.split('\t').first,
    'end': sha,
    'repositorySeconds': end - start,
    'appSeconds': end - firstApp,
    'firstParentMerges': int.parse(
      git(['rev-list', '--count', '--first-parent', '--merges', sha]),
    ),
    'nonMergeCommits': int.parse(
      git(['rev-list', '--count', '--no-merges', sha]),
    ),
    'startUtc': DateTime.fromMillisecondsSinceEpoch(
      start * 1000,
      isUtc: true,
    ).toIso8601String(),
    'endUtc': DateTime.fromMillisecondsSinceEpoch(
      end * 1000,
      isUtc: true,
    ).toIso8601String(),
  };
  if (sha == baseline &&
      (stats['repositorySeconds'] != 4299 || stats['appSeconds'] != 4189)) {
    throw StateError('The frozen PR 7 timeline no longer matches.');
  }
  final out = File('app/build/bench/timeline.json');
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(stats));
  stdout.writeln('MEDIFLOW_TIMELINE ${jsonEncode(stats)}');
}
