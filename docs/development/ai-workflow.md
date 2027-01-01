# Mit KI an MediFlow arbeiten

Beginne mit [AGENTS.md](../../AGENTS.md). Für eine neue Sitzung reichen meist die betreffende Fachregel, ein Einstieg in den Code und ein Test mit klarer Erwartung. Das [Glossar](../architecture/glossary.md) hilft bei mehrdeutigen Begriffen.

## Den Kontext auswählen

| Frage | Wo nachsehen? |
| --- | --- |
| Was soll für die Person am Empfang passieren? | [Handbuch](../manual.md) für Abläufe und Rollen, [Praxiszeit](../architecture/booking-time.md) für Zeitgrenzen |
| Welche Schicht ist zuständig? | [Architektur](../architecture/architecture.md) für Datenflüsse, danach die aktuelle Implementierung und ihre Aufrufer |
| Wie belege ich das Verhalten? | [Testauswahl](../testing/testing.md) für Hauptfall, Gegenprobe und Grenzen des Nachweises |
| Warum wurde etwas so umgesetzt? | [Session-Logs](../../session-logs/) und zugehöriger PR für frühere Entscheidungen. Den aktuellen Stand im Branch prüfen. |

Kläre den Betriebsmodus früh. Die lokale Demo nutzt eine Rollenauswahl. Im verbundenen Debug-Betrieb prüft der Server Sitzung, Rolle und Standort. Der Präsentationsmodus hat eigene flüchtige Daten und vorbereitete Antworten. Ein erfolgreicher Durchlauf der Präsentation belegt daher weder Serverberechtigungen noch echte Konkurrenz zwischen Geräten.

Wenn Beschreibung, Test und Code voneinander abweichen, benenne die abweichenden Erwartungen mit Fundstellen. Kläre offene fachliche Entscheidungen mit Jonas, bevor du den Sollwert eines Tests änderst.

## Vorlage für einen Auftrag

```text
Ziel und sichtbares Ergebnis für die betroffene Rolle
Betriebsmodus, Standort und synthetischer Ausgangszustand
Erlaubter Änderungsbereich und ausdrücklich unveränderte Abläufe
Hauptfall mit erwartetem Ergebnis in der UI und im Speicher
Gegenprobe mit erwartetem Fehler oder unverändertem Zustand
Gewünschter Nachweis und offene Entscheidung für das Review
```

### Beispiel für eine reine Prüfung

> Prüfe W-02 in der lokalen Demo für den Empfang in Mitte. Ein Angebot
> wird am 15. Januar 2098 um 06:00 Uhr Berliner Zeit erstellt, der Termin
> beginnt um 08:00 Uhr. Zwei passende Anfragen liegen vor. Prüfe getrennt
> die Annahme um 07:59:59,999 Uhr und um 08:00 Uhr. Im ersten Fall erwarte
> ich genau einen lokalen Termin für die erste Anfrage. Im zweiten Fall
> bleibt die zweite Anfrage ohne Angebot und es gibt keinen Termin.
> Vergleiche die Erwartungen mit dem Drift-Test. Lass App und Tests
> unverändert und kennzeichne, ob du den Test ausgeführt hast.

Der [Test](../../app/test/appointments/waitlist_deadline_test.dart) nutzt UTC. Im Januar entspricht 07:00 UTC hier 08:00 Uhr Praxiszeit. Für die beiden Versuche braucht man jeweils den ursprünglichen Zustand, weil eine erfolgreiche Annahme das Angebot bereits verbraucht.

## Änderungen übergeben

1. Prüfe `git status --short` und grenze eigene Änderungen ein. Verwende nur synthetische Beispiele. Halte Patientendaten, Zugangsdaten, private Nachrichten und lokale Pfade aus Prompts, Diffs und Protokollen heraus.
2. Trenne Darstellung, Riverpod-Zustand und Drift-Zugriffe. Prüfe bei Änderungen am Datenfluss auch, welche Felder das Gerät verlassen dürfen. Bei Reservierungen bleiben Titel und Profil-ID lokal.
3. Vergleiche den Diff mit dem Auftrag. Suche gezielt nach entfernten Erwartungen, übersprungenen Tests und Änderungen außerhalb des vereinbarten Bereichs. Dokumentiere ausgeführte und ausgefallene Prüfungen getrennt.
4. Lege eine [Sitzungszusammenfassung](../../session-logs/README.md) mit tatsächlichen Beteiligten und offenen Fragen an. Die [Rollenliste](../../agents/README.md) beschreibt mögliche Aufgaben. Ein Selbstcheck durch denselben Agenten ist keine unabhängige Prüfung.
5. Beachte die [Commit-Zuordnung](../../AGENTS.md#commit-attribution) und verlinke die Zusammenfassung im [Pull Request](../../.github/pull_request_template.md). Jonas entscheidet über Freigabe und Veröffentlichung.
