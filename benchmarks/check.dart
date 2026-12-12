import 'dart:convert';

import 'evaluate.dart' as evaluator;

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
}
