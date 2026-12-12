import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('app/build/bench');
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('${dir.path}/$name.json').readAsStringSync());
  final runtime = read('runtime');
  final timeline = read('timeline');
  final eval = read('evaluation');
  final stats = runtime['summary'] as Map;
  final report = StringBuffer('## MediFlow Bench · team-v1\n\n')
    ..writeln(
      'Local task, one code snapshot. No official Flutter Bench score.\n',
    )
    ..writeln(
      'Outcome **${eval['outcome']}** · Quality **${eval['quality']}** · Weighted **${eval['score']}**\n',
    )
    ..writeln(
      'PR 7 snapshot · ${timeline['repositorySeconds']} s since initial commit, including CI and waiting.\n',
    )
    ..writeln('### Linux host timings · Flutter test\n')
    ..writeln('| Operation | Samples | Median (ms) | P95 (ms) |')
    ..writeln('|---|---:|---:|---:|');
  for (final entry in stats.entries) {
    final r = entry.value;
    report.writeln(
      '| ${entry.key} | ${r['n']} | ${r['medianMs'].toStringAsFixed(3)} | ${r['p95Ms'].toStringAsFixed(3)} |',
    );
  }
  report.writeln(
    '\nWall-clock samples are diagnostic only. See the separate scroll job for frame timings.',
  );
  File('${dir.path}/summary.md').writeAsStringSync(report.toString());
  stdout.write(report);
}
