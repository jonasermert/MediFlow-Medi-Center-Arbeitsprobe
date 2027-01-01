import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';

enum AnswerMode { model, search, unavailable, none }

class HandbookSource {
  const HandbookSource._(
    this.id,
    this.title,
    this.section,
    this.revision,
    this.version,
    this.site,
    this.sentences,
    this.quotes,
  );

  final int version;
  final String id, title, section, revision;
  final Site? site;
  final List<String> sentences, quotes;

  factory HandbookSource.parse(Object? raw, Site activeSite) {
    if (raw
        case {
          'id': String id,
          'title': String title,
          'section': String section,
          'revision': String revision,
          'version': int version,
          'status': 'approved',
          'site': String scope,
          'sentences': List sentences,
          'quotes': List quotes,
        }
        when version > 0 &&
            (scope == 'both' || scope == activeSite.name) &&
            [id, title, section, revision].every((v) => v.trim().isNotEmpty) &&
            sentences.isNotEmpty &&
            quotes.isNotEmpty &&
            sentences.every((s) => s is String && s.trim().isNotEmpty) &&
            quotes.every(sentences.contains) &&
            quotes.toSet().length == quotes.length) {
      return HandbookSource._(
        id,
        title,
        section,
        revision,
        version,
        scope == 'both' ? null : activeSite,
        List<String>.unmodifiable(sentences),
        List<String>.unmodifiable(quotes),
      );
    }
    throw const FormatException('Ungültiger Beleg');
  }
}

class AssistantReply {
  const AssistantReply._(this.mode, this.sources);

  final AnswerMode mode;
  final List<HandbookSource> sources;

  factory AssistantReply.parse(Map<String, dynamic> data, Site site) {
    final raw = data['sources'];
    final mode = AnswerMode.values
        .where((m) => m.name == data['mode'])
        .firstOrNull;
    if (mode == null ||
        data['site'] != site.name ||
        raw is! List ||
        raw.length > 2 ||
        raw.isEmpty != (mode == AnswerMode.none)) {
      throw const FormatException('Ungültige Handbuchantwort');
    }
    final sources = [
      for (final entry in raw) HandbookSource.parse(entry, site),
    ];
    if (sources.map((s) => s.id).toSet().length != sources.length) {
      throw const FormatException('Doppelter Beleg');
    }
    return AssistantReply._(mode, List.unmodifiable(sources));
  }
}

typedef AskHandbook =
    Future<AssistantReply> Function(Site site, String question);

final assistantApiProvider = Provider<AskHandbook>((ref) {
  final session = ref.watch(sessionProvider);
  return (site, question) async {
    if (!session.canAsk || session.site != site) {
      throw StateError('Kein Zugriff auf das Handbuch');
    }
    final (code, body) = await session.grant!.connection.request(
      path: '/api/assistant',
      payload: {'site': site.name, 'question': question},
      // Local model startup can take longer than queue synchronization.
      timeout: const Duration(seconds: 42),
    );
    if (code != 200) throw const FormatException();
    return AssistantReply.parse(body, site);
  };
});
