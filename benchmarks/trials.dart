import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'evaluate.dart' as evaluator;

const starter = '072357ad132dfa59c2c1e42679f679b8166c9af3';

Map<String, Object?> aggregate(List<Map<String, dynamic>> records) {
  final ids = <String>{};
  final scores = <double>[];
  final durations = <int>[];
  var passes = 0;
  if (records.length != 5)
    throw const FormatException('Supply exactly five attempts.');
  for (final row in records) {
    final id = row['id'];
    if (row['task'] != 'team-v1' ||
        row['starter'] != starter ||
        id is! String ||
        id.isEmpty ||
        !ids.add(id)) {
      throw const FormatException(
        'Expected unique trial IDs and a common task and starter.',
      );
    }
    if (row['status'] == 'infrastructure_error') continue;
    if (row['status'] != 'complete')
      throw const FormatException('Unknown trial status.');
    final started = DateTime.parse(row['startedUtc'] as String);
    final ended = DateTime.parse(row['endedUtc'] as String);
    if (!started.isUtc || !ended.isUtc || !ended.isAfter(started)) {
      throw const FormatException('Check trial timestamps and UTC offsets.');
    }
    final result = row['evaluation'] as Map;
    final outcomes = Map<String, bool>.from(result['outcomeChecks'] as Map);
    final quality = Map<String, bool>.from(result['qualityChecks'] as Map);
    if (result['task'] != 'team-v1' ||
        outcomes.length != evaluator.contracts.length ||
        !outcomes.keys.toSet().containsAll(evaluator.contracts) ||
        quality.length != 2 ||
        !quality.keys.toSet().containsAll({'analysisClean', 'formatted'})) {
      throw const FormatException('Incompatible rubric.');
    }
    final grade = evaluator.grade(outcomes, quality);
    if (grade['functionalPass'] == true) passes++;
    scores.add(grade['score'] as double);
    durations.add(ended.difference(started).inMilliseconds);
  }
  double? mean;
  double? sd;
  if (scores.isNotEmpty) {
    final avg = scores.reduce((a, b) => a + b) / scores.length;
    mean = avg;
    sd = sqrt(
      scores.map((s) => pow(s - avg, 2)).reduce((a, b) => a + b) /
          scores.length,
    );
  }
  return {
    'task': 'team-v1',
    'completed': scores.length,
    'infraErrors': 5 - scores.length,
    'passes': passes,
    'pass@5': passes > 0,
    'pass^5': passes == 5,
    'mean': mean,
    'populationSD': sd,
    'meanElapsedSeconds': durations.isEmpty
        ? null
        : durations.reduce((a, b) => a + b) / durations.length / 1000,
  };
}

void main(List<String> args) {
  final rows = (jsonDecode(File(args.single).readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(aggregate(rows)));
}
