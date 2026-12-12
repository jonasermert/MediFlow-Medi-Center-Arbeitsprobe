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
  final baseline = jsonDecode(
    File('benchmarks/baseline.json').readAsStringSync(),
  );
  final report = StringBuffer('## MediFlow Bench · team-v1\n\n')
    ..writeln(
      'Local task, one code snapshot. No official Flutter Bench score.\n',
    )
    ..writeln(
      'Outcome **${eval['outcome']}** · Quality **${eval['quality']}** · Weighted **${(100 * eval['score']).toStringAsFixed(1)}/100** (first run 82.5)\n',
    );
  for (final checks in [eval['outcomeChecks'], eval['qualityChecks']]) {
    checks.forEach(
      (name, pass) => report.writeln('- ${pass ? "PASS" : "FAIL"} · $name'),
    );
  }
  report
    ..writeln(
      '\nGit interval · ${timeline['repositorySeconds']} s since initial commit, including CI and waiting. End commit `${timeline['end'].substring(0, 7)}`.\n',
    )
    ..writeln('### Host timings · Flutter test\n')
    ..writeln(
      '| Operation | Samples | Median (ms) | P95 (ms) | First median (ms) |',
    )
    ..writeln('|---|---:|---:|---:|---:|');
  for (final entry in stats.entries) {
    final r = entry.value;
    report.writeln(
      '| ${entry.key} | ${r['n']} | ${r['medianMs'].toStringAsFixed(4)} | ${r['p95Ms'].toStringAsFixed(3)} | ${baseline['runtime'][entry.key]['medianMs']} |',
    );
  }
  report.writeln(
    '\nTimings vary across runners. They do not affect the score. See the separate scroll job for frame timings.',
  );
  File('${dir.path}/summary.md').writeAsStringSync(report.toString());
  stdout.write(report);
}
