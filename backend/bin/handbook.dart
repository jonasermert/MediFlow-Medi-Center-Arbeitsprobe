import 'dart:convert';
import 'dart:math';

/// A reviewed section is the smallest retrievable and citable unit.
class Passage {
  Passage.fromJson(Map<String, dynamic> row)
    : version = row['version'] as int,
      id = row['id'] as String,
      title = row['title'] as String,
      section = row['section'] as String,
      revision = row['revision'] as String,
      site = row['site'] as String,
      managerOnly = row['managerOnly'] as bool,
      sentences = List<String>.unmodifiable(row['sentences'] as List),
      terms = Set<String>.unmodifiable(
        _words((row['terms'] as List).join(' ')),
      ) {
    if (row['status'] != 'approved' ||
        version < 1 ||
        [id, title, section].any((value) => value.trim().isEmpty) ||
        DateTime.tryParse(revision)?.toIso8601String().split('T').first !=
            revision ||
        !{'center', 'north', 'both'}.contains(site) ||
        terms.isEmpty ||
        sentences.isEmpty ||
        sentences.any((s) => s.trim().isEmpty || s.length > 200)) {
      throw const FormatException('Invalid handbook section');
    }
  }

  final int version;
  final String id, title, section, revision, site;
  final bool managerOnly;
  final List<String> sentences;
  final Set<String> terms;

  late final words = Set<String>.unmodifiable({
    ...terms,
    ..._words('$section ${sentences.join(' ')}'),
  });

  bool readable(String activeSite, bool manager) =>
      (site == 'both' || site == activeSite) && (!managerOnly || manager);

  Map<String, Object> cite(List<String> quotes) => {
    'id': id,
    'title': title,
    'section': section,
    'revision': revision,
    'version': version,
    'status': 'approved',
    'site': site,
    'sentences': sentences,
    'quotes': quotes,
  };
}

Set<String> _words(String text) {
  final folded = text
      .toLowerCase()
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss');
  return RegExp(r'[a-z0-9]+').allMatches(folded).map((m) => m[0]!).toSet();
}

class Handbook {
  Handbook.fromJson(String json)
    : _sections = (jsonDecode(json) as List)
          .cast<Map<String, dynamic>>()
          .map(Passage.fromJson)
          .toList() {
    if (_sections.isEmpty ||
        _sections.map((s) => s.id).toSet().length != _sections.length) {
      throw const FormatException('Missing or duplicate section');
    }
  }

  final List<Passage> _sections;

  /// Binary term frequency, smoothed IDF and cosine similarity. Compute
  /// document frequencies only within the authorized corpus.
  List<Passage> retrieve(
    String question, {
    required String site,
    required bool manager,
  }) {
    final query = _words(question);
    if (!{'center', 'north'}.contains(site) ||
        query.contains(site == 'center' ? 'nord' : 'mitte')) {
      return [];
    }
    query.removeAll(const {
      'ich',
      'du',
      'wir',
      'sie',
      'wie',
      'was',
      'wo',
      'wer',
      'wann',
      'wird',
      'werden',
      'sind',
      'der',
      'die',
      'das',
      'den',
      'dem',
      'des',
      'ein',
      'eine',
      'einen',
      'es',
      'ist',
      'in',
      'von',
      'fuer',
      'im',
      'am',
      'an',
      'zu',
      'bei',
      'und',
      'oder',
      'mit',
      'mir',
      'bitte',
      'kann',
      'kannst',
      'muss',
      'soll',
      'unser',
      'unsere',
      'uns',
      'standort',
      'nuernberg',
      'mitte',
      'nord',
      'praxis',
      'empfang',
    });
    if (query.isEmpty) return [];
    final allowed = _sections.where((p) => p.readable(site, manager)).toList();
    final frequency = <String, int>{};
    for (final section in allowed) {
      for (final word in section.words) {
        frequency[word] = (frequency[word] ?? 0) + 1;
      }
    }
    double weight(String term) =>
        1 + log((allowed.length + 1) / (1 + (frequency[term] ?? 0)));
    double squaredLength(Iterable<String> terms) =>
        terms.fold(0.0, (sum, t) => sum + weight(t) * weight(t));
    final length = squaredLength(query);
    final hits = <({Passage passage, double score})>[];
    for (final passage in allowed) {
      // A shared filler word alone must never trigger generation.
      if (!query.any(passage.terms.contains)) continue;
      final overlap = query.intersection(passage.words);
      final score =
          squaredLength(overlap) / sqrt(length * squaredLength(passage.words));
      if (score >= 0.075) hits.add((passage: passage, score: score));
    }
    hits.sort((a, b) {
      final order = b.score.compareTo(a.score);
      return order == 0 ? a.passage.id.compareTo(b.passage.id) : order;
    });
    return hits.take(2).map((h) => h.passage).toList();
  }
}

typedef Generate =
    Future<List<String>> Function(String question, List<Passage> evidence);

/// The model generates an ordered, extractive answer. Source metadata always
/// comes from the handbook. Unverified model text never reaches the client.
class PracticeAssistant {
  PracticeAssistant(this.handbook, {this.generate});
  final Handbook handbook;
  final Generate? generate;

  Future<Map<String, Object>> ask(
    String question, {
    required String site,
    required bool manager,
  }) async {
    final evidence = handbook.retrieve(question, site: site, manager: manager);
    Map<String, Object> result(
      String mode,
      List<Map<String, Object>> sources,
    ) => {'site': site, 'mode': mode, 'sources': sources};
    if (evidence.isEmpty) return result('none', []);
    final model = generate;
    final excerpts = [for (final p in evidence) p.cite(p.sentences)];
    if (model == null) return result('search', excerpts);
    try {
      // The adapter must never change the reference used to validate its quotes.
      final quotes = await model(
        question,
        List<Passage>.unmodifiable(evidence),
      );
      if (quotes.isEmpty ||
          quotes.length > 4 ||
          quotes.toSet().length != quotes.length) {
        throw const FormatException();
      }
      final selected = <Passage, List<String>>{};
      for (final quote in quotes) {
        final source = evidence.singleWhere((p) => p.sentences.contains(quote));
        (selected[source] ??= []).add(quote);
      }
      // Never silently omit the best retrieval match from a multi-part answer.
      if (!selected.containsKey(evidence.first)) throw const FormatException();
      return result('model', [
        for (final entry in selected.entries) entry.key.cite(entry.value),
      ]);
    } catch (_) {
      return result('unavailable', excerpts);
    }
  }
}
