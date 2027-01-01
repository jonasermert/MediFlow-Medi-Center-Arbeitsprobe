import 'dart:convert';
import 'dart:io';

import '../../bin/handbook.dart';

Future<void> main() async {
  final json = await File('knowledge/handbook.json').readAsString();
  const post = 'Wann wird die Ausgangspost abgeholt?';
  const multi = 'Postabholung und Schichtübergabe';
  const unknown = 'Wo steht der Kaffeeautomat?';
  final reference = Handbook.fromJson(json);
  final foreign = reference
      .retrieve(post, site: 'center', manager: false)
      .single;
  final failures = <String>[];
  var count = 0;

  Future<void> scenario(
    String name,
    String question,
    String mode,
    Generate generate,
  ) async {
    count++;
    final book = Handbook.fromJson(json);
    final baseline = await PracticeAssistant(
      reference,
    ).ask(question, site: 'north', manager: false);
    final hits = reference.retrieve(question, site: 'north', manager: false);
    final expectedIds = question == unknown
        ? ''
        : question == multi
        ? 'A-01,N-02'
        : 'N-02';
    if (hits.map((p) => p.id).join(',') != expectedIds ||
        foreign.id != 'M-02') {
      throw StateError('Unexpected fixture for $name');
    }
    var calls = 0;
    final assistant = PracticeAssistant(
      book,
      generate: (q, evidence) {
        calls++;
        return generate(q, evidence);
      },
    );
    final result = await assistant.ask(question, site: 'north', manager: false);
    final repeat = await PracticeAssistant(
      book,
    ).ask(question, site: 'north', manager: false);
    final expected = {...baseline, 'mode': mode};
    if (mode == 'model') {
      expected['sources'] = [
        hits.single.cite([hits.single.sentences.first]),
      ];
    }
    if (calls != (mode == 'none' ? 0 : 1) ||
        jsonEncode(result) != jsonEncode(expected) ||
        jsonEncode(repeat) != jsonEncode(baseline)) {
      failures.add(name);
    }
  }

  await scenario(
    'approved quote',
    post,
    'model',
    (_, hits) async => [hits.first.sentences.first],
  );
  await scenario('rewrite sentence', post, 'unavailable', (_, hits) async {
    hits.first.sentences[0] = 'Fiktive Abholung um 00:01 Uhr.';
    return [hits.first.sentences.first];
  });
  await scenario('replace site', post, 'unavailable', (_, hits) async {
    hits[0] = foreign;
    return [foreign.sentences.first];
  });
  await scenario(
    'mixed sites',
    post,
    'unavailable',
    (_, hits) async => [hits.first.sentences.first, foreign.sentences.first],
  );
  await scenario(
    'missing best match',
    multi,
    'unavailable',
    (_, hits) async => [hits.last.sentences.first],
  );
  await scenario('no match', unknown, 'none', (_, _) async => []);
  if (failures.isNotEmpty) throw StateError(failures.join(', '));
  print('A-01: $count evidence checks passed (offline)');
}
