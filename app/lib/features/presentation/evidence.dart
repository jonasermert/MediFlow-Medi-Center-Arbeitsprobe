import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';

// Two synthetic, non-manager examples only. The test compares these to the
// reviewed handbook. The full server corpus never ships in the app.
const mailExamples = {
  Site.center: (
    id: 'M-02',
    title: 'Empfang Mitte',
    answer: 'Die Ausgangspost in Mitte wird werktags um 13:30 Uhr abgeholt.',
    detail:
        'Lege frankierte Briefe bis 13:15 Uhr in die blaue Ablage am Empfang.',
    revision: '2026-12-12',
  ),
  Site.north: (
    id: 'N-02',
    title: 'Empfang Nord',
    answer: 'Die Ausgangspost in Nord wird werktags um 14:30 Uhr abgeholt.',
    detail: 'Lege frankierte Briefe bis 14:15 Uhr in die grüne Ablage im Büro.',
    revision: '2026-12-12',
  ),
};

class HandbookCase extends StatefulWidget {
  const HandbookCase({super.key});
  @override
  State<HandbookCase> createState() => _HandbookCaseState();
}

class _HandbookCaseState extends State<HandbookCase> {
  Site _site = Site.center;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final example = mailExamples[_site]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          'Vorbereitetes Beispiel · ohne KI-Aufruf',
          style: theme.textTheme.labelLarge,
        ),
        SegmentedButton<Site>(
          segments: const [
            ButtonSegment(value: Site.center, label: Text('Mitte')),
            ButtonSegment(value: Site.north, label: Text('Nord')),
          ],
          selected: {_site},
          onSelectionChanged: (sites) => setState(() => _site = sites.single),
        ),
        Text(
          'Wann wird die Post abgeholt?',
          style: theme.textTheme.titleMedium,
        ),
        Semantics(
          liveRegion: true,
          child: Text(example.answer, style: theme.textTheme.bodyLarge),
        ),
        Card.filled(
          margin: EdgeInsets.zero,
          child: ExpansionTile(
            key: ValueKey(example.id),
            title: Text('Quelle · ${example.id}'),
            subtitle: Text('${example.title} · Postabholung'),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Stand ${example.revision}',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Text(
                example.answer,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(example.detail),
            ],
          ),
        ),
      ],
    );
  }
}

// Frozen PR 13 sample, workflow 48969632385, job 150617245209.
// The live app never runs the benchmark on a visitor's device.
const operations = [
  (operation: '1.000 Profile laden', median: 1.3275, p95: 2.19),
  (operation: 'Ticket aufrufen', median: 1.9825, p95: 3.586),
  (operation: 'Termin buchen', median: 2.79, p95: 4.672),
  (operation: 'Doppelbuchung ablehnen', median: 2.5055, p95: 3.438),
];

String _ms(double value) => value.toStringAsFixed(2).replaceAll('.', ',');

class ResultsCase extends StatelessWidget {
  const ResultsCase({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget bar(String label, double time) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label · ${_ms(time)} ms',
            semanticsLabel: '$label, ${_ms(time)} Millisekunden',
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: time / 50,
              minHeight: 10,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Entwicklung bis PR 7', style: theme.textTheme.labelLarge),
                Text('1 h 11 min 39 s', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 6),
                const Text(
                  'Vom ersten Commit bis zum Merge von PR 7, einschließlich CI und Wartezeiten. Die aktive Arbeitszeit ist unbekannt.',
                ),
              ],
            ),
          ),
        ),
        const ExpansionTile(
          title: Text('Entwicklungsschritte'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Text('PR 1–7 · Warteliste, Kartei, Termine und Team'),
            SizedBox(height: 8),
            Text('PR 8–9 · Benchmarks und anpassbare Kartei'),
            SizedBox(height: 8),
            Text('PR 10–12 · Synchronisierung, Reservierung und Rollen'),
            SizedBox(height: 8),
            Text('PR 13 · Praxisassistent mit Quellen'),
            SizedBox(height: 8),
            Text(
              'Stand 12.12.2026 · benchmarks/HISTORY.md und Sitzungsprotokolle',
            ),
          ],
        ),
        Card.filled(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Scrollen in der Kartei',
                  style: theme.textTheme.titleMedium,
                ),
                const Text('Mittlere Rasterzeit bei 1.000 Profilen'),
                bar('PR 8', 43.49),
                bar('PR 9', 34.62),
                const SizedBox(height: 12),
                const Text(
                  'Die Rasterzeit sank um rund 20 %. Trotzdem überschritt jedes Bild das Zeitbudget.',
                ),
                const SizedBox(height: 6),
                Text(
                  'Sitzung 06 · Linux/Xvfb · zwei Läufe je Version · Skala 0–50 ms',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        ExpansionTile(
          title: const Text('Datenbankzeiten · PR 13'),
          subtitle: const Text('100 Messungen je Vorgang'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            for (final row in operations) ...[
              Text(row.operation, style: theme.textTheme.titleSmall),
              Text('Median ${_ms(row.median)} ms · P95 ${_ms(row.p95)} ms'),
              const SizedBox(height: 10),
            ],
            const Text(
              'P95 gibt an, welche Zeit 95 % der Messungen höchstens benötigten.',
            ),
            const SizedBox(height: 8),
            Text(
              'MediFlow Bench · Lauf 48969632385 · Flutter 3.50.3',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}
