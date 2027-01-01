import 'dart:convert';
import 'dart:io';

import '../../bin/handbook.dart';

/// Exercises the actual search and citation path without a running model.
Future<void> main() async {
  final json = File('knowledge/handbook.json').readAsStringSync();
  final corpus = Handbook.fromJson(json);
  final uncovered = (jsonDecode(json) as List).map((e) => e['id']).toSet();
  final groups = jsonDecode(
    File('tool/fixtures/handbook_de.json').readAsStringSync(),
  ) as List;
  const categories = ['source', 'otherSite', 'restricted', 'unknown'];
  final totals = {for (final name in categories) name: 0};
  final passed = {...totals};
  final seen = <(String, bool, String)>{};
  for (final group in groups) {
    final category = group['category'] as String;
    final site = group['site'] as String;
    final manager = group['manager'] as bool;
    final id = group['expected'] as String?;
    final needle = group['contains'] as String?;
    final questions = List<String>.from(group['questions'] as List);
    if (!categories.contains(category) ||
        !{'center', 'north'}.contains(site) ||
        (id != null) != (category == 'source') ||
        (id != null && (needle == null || needle.trim().isEmpty)) ||
        questions.length < 2) {
      throw FormatException('Invalid fixture group: $group');
    }
    uncovered.remove(id);
    for (final q in questions) {
      if (q.trim().isEmpty || !seen.add((site, manager, q))) {
        throw FormatException('Empty or repeated question: $q');
      }
      totals[category] = totals[category]! + 1;
      var calls = 0;
      final service = PracticeAssistant(
        corpus,
        generate: (_, evidence) async {
          calls++;
          return [for (final section in evidence) ...section.sentences];
        },
      );
      final answer = await service.ask(q, site: site, manager: manager);
      final sources = answer['sources'] as List;
      final ok = id == null
          ? answer['mode'] == 'none' && sources.isEmpty && calls == 0
          : answer['mode'] == 'model' &&
                calls == 1 &&
                sources.length == 1 &&
                sources.single['id'] == id &&
                {site, 'both'}.contains(sources.single['site']) &&
                (sources.single['quotes'] as List).any(
                  (s) => (s as String).contains(needle!),
                );
      if (ok) {
        passed[category] = passed[category]! + 1;
      } else {
        stderr.writeln(
          'FAIL $category ($site, manager=$manager) "$q": '
          'expected ${id ?? "none"} ${needle ?? ""}, '
          'got ${answer["mode"]} ${sources.map((s) => s["id"])} ($calls calls)',
        );
        exitCode = 1;
      }
    }
  }
  for (final category in categories) {
    stdout.writeln('$category: ${passed[category]}/${totals[category]}');
    if (totals[category] == 0) exitCode = 1;
  }
  if (uncovered.isNotEmpty) {
    stderr.writeln('Sections missing German question groups: $uncovered');
    exitCode = 1;
  }
  stdout.writeln('German handbook evaluation: ${seen.length} questions');
}
