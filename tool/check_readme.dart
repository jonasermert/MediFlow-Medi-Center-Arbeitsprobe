import 'dart:io';

// Run from the repository root. Each excerpt follows a link to its source.
// Ignore the common indentation removed when a method body is quoted.
String _dedent(String block) {
  final lines = block.trimRight().split('\n');
  final indent = lines
      .where((line) => line.trim().isNotEmpty)
      .map((line) => line.length - line.trimLeft().length)
      .reduce((a, b) => a < b ? a : b);
  return lines
      .map((line) => line.trim().isEmpty ? '' : line.substring(indent))
      .join('\n');
}

bool _containsExcerpt(File source, String excerpt) {
  final lines = source.readAsLinesSync();
  final excerptLines = excerpt.split('\n');
  final size = excerptLines.length;
  for (var start = 0; start + size <= lines.length; start++) {
    if (lines[start].trim() != excerptLines.first.trim()) continue;
    final candidate = lines.sublist(start, start + size).join('\n');
    if (_dedent(candidate) == excerpt) return true;
  }
  return false;
}

List<String> _check(String section) {
  final snippets = <String>[];
  final fences = RegExp(r'^```(?:dart|sql)\n([\s\S]*?)\n```$', multiLine: true);
  final links = RegExp(r'\]\(\.\./((?:app|backend)/[^)]+\.(?:dart|sql))\)');
  for (final match in fences.allMatches(section)) {
    final prior = links.allMatches(section.substring(0, match.start));
    if (prior.isEmpty) throw StateError('Link the source before the excerpt.');
    final source = File(prior.last[1]!);
    final excerpt = _dedent(match[1]!);
    if (!_containsExcerpt(source, excerpt)) {
      throw StateError(
        'Manual excerpt differs from ${source.path} at ${excerpt.split('\n').first}',
      );
    }
    snippets.add('${source.path}\n$excerpt');
  }
  return snippets;
}

void main() {
  final sections = File('docs/manual.md').readAsStringSync().split('\n## English\n');
  if (sections.length != 2) {
    throw StateError('Expected German and English sections.');
  }
  final de = _check(sections.first);
  final en = _check(sections.last);
  if (de.isEmpty || de.length != en.length || de.join('\n') != en.join('\n')) {
    throw StateError(
      'Use the same code excerpts and sources in both languages.',
    );
  }
  stdout.writeln('Verified ${de.length} linked excerpts in each language.');
}
