import 'dart:convert';

import 'evaluate.dart' as evaluator;
import 'trials.dart';

void check(bool valid) {
  if (!valid) throw StateError('Grader self-test failed');
}

void main() {
  final events = <String>[];
  var id = 0;
  for (final name in evaluator.contracts) {
    events.add(
      jsonEncode({
        'type': 'testStart',
        'test': {'id': id, 'name': name},
      }),
    );
    events.add(
      jsonEncode({
        'type': 'testDone',
        'testID': id,
        'result': id == 1 ? 'failure' : 'success',
        'skipped': id == 2,
      }),
    );
    id++;
  }
  var rejected = false;
  try {
    evaluator.readOutcomes(events.join('\n'));
  } on StateError {
    rejected = true;
  }
  check(rejected);
  events.add('{"type":"done","success":false}');
  final outcomes = evaluator.readOutcomes(events.join('\n'));
  final results = evaluator.grade(outcomes, {'format': true, 'analysis': true});
  check(results['outcome'] == 0.5);
  check(results['functionalPass'] == false);
  check(results['score'] == 0.675);
  final fixtures = [
    for (var i = 0; i < 5; i++)
      <String, dynamic>{
        'task': 'team-v1',
        'starter': starter,
        'id': 'fixture-$i',
        'startedUtc': '2026-01-01T00:00:00Z',
        'endedUtc': '2026-01-01T00:01:00Z',
        'status': i == 4 ? 'infrastructure_error' : 'complete',
        'evaluation': {
          'task': 'team-v1',
          'outcomeChecks': {
            for (final name in evaluator.contracts) name: i == 0,
          },
          'qualityChecks': {'analysisClean': true, 'formatted': true},
        },
      },
  ];
  final rollup = aggregate(fixtures);
  check(rollup['pass@5'] == true && rollup['pass^5'] == false);
  check(rollup['passes'] == 1 && rollup['infraErrors'] == 1);
  check(rollup['meanElapsedSeconds'] == 60);
  check(((rollup['mean'] as double) - 0.5125).abs() < 0.00001);
  fixtures[1]['id'] = fixtures[0]['id'];
  try {
    aggregate(fixtures);
    throw StateError('Duplicate trials must be rejected');
  } on FormatException {
    // Expected.
  }
}
