import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/booking_schedule.dart';
import 'cases.dart';
import 'evidence.dart';
import 'run.dart';

class PresentationButton extends StatelessWidget {
  const PresentationButton({super.key, this.enabled = true});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.slideshow_outlined),
      label: const Text('Präsentation starten'),
      onPressed: enabled
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const Presentation()),
            )
          : null,
    );
  }
}

class Presentation extends StatefulWidget {
  const Presentation({super.key});
  @override
  State<Presentation> createState() => _PresentationState();
}

class _PresentationState extends State<Presentation> {
  int _run = 0;

  @override
  Widget build(BuildContext context) {
    return _Tour(key: ValueKey(_run), restart: () => setState(() => _run++));
  }
}

enum _Station {
  queue(
    'Warteliste',
    Icons.schedule,
    'Am Empfang',
    'Rufe A12 auf. Beobachte die Zahl der Wartenden und nimm den Aufruf zurück.',
    'QueueController speichert den Wechsel zuerst in SQLite. Erst danach zeigt die Oberfläche den neuen Status.',
  ),
  booking(
    'Termin',
    Icons.event_outlined,
    'Zwei Plätze, eine Uhrzeit',
    'Merke für Mira Demo 09:00 Uhr vor. Ein zweiter Empfang war schneller. Finde eine freie Ersatzzeit.',
    'Der Rundgang simuliert die Serverantwort. Die App speichert die Vormerkung und vergibt für die Ersatzzeit eine neue Anfrage-ID.',
  ),
  team(
    'Team',
    Icons.groups_outlined,
    'Schichtübergabe',
    'Ordne die offene Aufgabe einer Person zu und markiere sie anschließend als erledigt.',
    'Workspace schreibt die Zuordnung in Drift. Riverpod lädt die Aufgaben nach jeder Änderung neu.',
  ),
  handbook(
    'Handbuch',
    Icons.menu_book_outlined,
    'Eine Frage, zwei Quellen',
    'Vergleiche die Abholzeiten in Mitte und Nord. Öffne die Quelle, um auch den Annahmeschluss zu sehen.',
    'Hier siehst du zwei vorbereitete Auszüge. In der Server-Demo prüft der Assistent jeden Antwortsatz gegen das freigegebene Handbuch.',
  ),
  results(
    'Messwerte',
    Icons.insights,
    'Was wurde gemessen?',
    'Vergleiche Entwicklungszeit, Scrollverhalten und Datenbankzugriffe. Die Messwerte stammen aus dokumentierten Testläufen.',
    'Die Git-Zeiten enthalten Wartezeiten. Die Laufzeitmessungen entstanden auf einem Linux-Rechner in der CI.',
  );

  const _Station(this.label, this.icon, this.title, this.prompt, this.note);
  final String label, title, prompt, note;
  final IconData icon;
}

class _Tour extends StatefulWidget {
  const _Tour({super.key, required this.restart});
  final VoidCallback restart;

  @override
  State<_Tour> createState() => _TourState();
}

class _TourState extends State<_Tour> {
  late final _reservations = TourReservations(PracticeTime.now());
  late final _desk = createTourDesk(_reservations);
  _Station _current = _Station.queue;

  @override
  void dispose() {
    _desk.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rundgang zurücksetzen?'),
        content: const Text(
          'Nur die Änderungen dieser Präsentation werden verworfen. Die App-Daten bleiben erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Zurücksetzen'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) widget.restart();
  }

  Future<void> _choose() async {
    final station = await showModalBottomSheet<_Station>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in _Station.values)
              ListTile(
                selected: _current == item,
                title: Text('${item.index + 1} · ${item.label}'),
                leading: Icon(item.icon),
                onTap: () => Navigator.pop(context, item),
              ),
          ],
        ),
      ),
    );
    if (mounted && station != null) setState(() => _current = station);
  }

  @override
  Widget build(BuildContext context) {
    final index = _current.index;
    final last = _current == _Station.results;
    final theme = Theme.of(context);
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(_current.icon, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Station ${index + 1} von ${_Station.values.length} · ${_current.label}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _current.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(_current.prompt, style: theme.textTheme.bodyLarge),
      ],
    );
    final exercise = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        switch (_current) {
          _Station.queue => const QueueCase(),
          _Station.booking => BookingCase(_reservations),
          _Station.team => const TeamCase(),
          _Station.handbook => const HandbookCase(),
          _Station.results => const ResultsCase(),
        },
        const SizedBox(height: 16),
        Text(
          _current.note,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );

    return UncontrolledProviderScope(
      container: _desk,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Präsentation schließen',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
          title: const Text('Rundgang'),
          actions: [
            IconButton(
              tooltip: 'Station wählen',
              onPressed: _choose,
              icon: const Icon(Icons.format_list_numbered),
            ),
            IconButton(
              tooltip: 'Rundgang zurücksetzen',
              onPressed: _reset,
              icon: const Icon(Icons.restart_alt),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: (index + 1) / _Station.values.length,
                    semanticsLabel: 'Fortschritt im Rundgang',
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 740;
                        return SingleChildScrollView(
                          key: ValueKey(_current),
                          padding: const EdgeInsets.all(20),
                          child: wide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 4, child: intro),
                                    const SizedBox(width: 32),
                                    Expanded(flex: 6, child: exercise),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    intro,
                                    const SizedBox(height: 20),
                                    exercise,
                                  ],
                                ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        IconButton.outlined(
                          tooltip: 'Vorige Station',
                          onPressed: index == 0
                              ? null
                              : () => setState(
                                  () => _current = _Station.values[index - 1],
                                ),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: last
                                ? () => Navigator.pop(context)
                                : () => setState(
                                    () => _current = _Station.values[index + 1],
                                  ),
                            child: Text(last ? 'Beenden' : 'Weiter'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
