import 'dart:convert';
import 'dart:io';

const contracts = {
  'assign_ui',
  'owner_lifecycle',
  'site_isolation',
  'read_only_guest',
};

Map<String, bool> readOutcomes(String events) {
  final names = <int, String>{};
  final results = <String, bool>{};
  var complete = false;
  for (final line in const LineSplitter().convert(events)) {
    if (!line.startsWith('{')) continue;
    final event = jsonDecode(line);
    if (event['type'] == 'testStart') {
      final test = event['test'];
      names[test['id'] as int] = test['name'] as String;
    } else if (event['type'] == 'testDone') {
      final name = names[event['testID']];
      if (name == null || !contracts.contains(name)) continue;
      if (results.containsKey(name))
        throw StateError('Duplicate contract: $name');
      results[name] =
          event['result'] == 'success' &&
          event['skipped'] != true &&
          event['hidden'] != true;
    } else if (event['type'] == 'done') {
      complete = true;
    }
  }
  if (!complete || !results.keys.toSet().containsAll(contracts)) {
    throw StateError('Incomplete grader run. No score recorded.');
  }
  return results;
}

Map<String, Object> grade(
  Map<String, bool> outcomes,
  Map<String, bool> quality,
) {
  double fraction(Map<String, bool> checks) =>
      checks.values.where((v) => v).length / checks.length;
  final outcome = fraction(outcomes);
  final hygiene = fraction(quality);
  return {
    'task': 'team-v1',
    'outcomeChecks': outcomes,
    'qualityChecks': quality,
    'outcome': outcome,
    'quality': hygiene,
    'score': (65 * outcome + 35 * hygiene) / 100,
    'functionalPass': outcome == 1,
  };
}

Future<void> main() async {
  final out = File('app/build/bench/evaluation.json');
  if (out.existsSync()) out.deleteSync();
  Future<ProcessResult> run(String cmd, List<String> args) async {
    final r = await Process.run(
      cmd,
      args,
      workingDirectory: 'app',
      runInShell: Platform.isWindows,
    );
    if (r.exitCode != 0) {
      stderr.write(r.stdout);
      stderr.write(r.stderr);
    }
    return r;
  }

  final tests = await run('flutter', [
    'test',
    '--no-pub',
    '--machine',
    'benchmark/agent_test.dart',
  ]);
  final outcomes = readOutcomes(tests.stdout as String);
  if (tests.exitCode != 0 && outcomes.values.every((v) => v)) {
    throw StateError('Flutter test infrastructure failed.');
  }
  final analysis = await run('dart', ['analyze', '--fatal-infos', 'lib']);
  final format = await run('dart', [
    'format',
    '--output=none',
    '--set-exit-if-changed',
    'lib',
  ]);
  if (!{0, 1, 2, 3}.contains(analysis.exitCode) ||
      !{0, 1}.contains(format.exitCode)) {
    throw StateError('Quality check unavailable.');
  }
  final result = grade(outcomes, {
    'analysisClean': analysis.exitCode == 0,
    'formatted': format.exitCode == 0,
  });
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(result));
  stdout.writeln('MEDIFLOW_EVAL ${jsonEncode(result)}');
  if (result['functionalPass'] != true || analysis.exitCode != 0) exitCode = 1;
}
