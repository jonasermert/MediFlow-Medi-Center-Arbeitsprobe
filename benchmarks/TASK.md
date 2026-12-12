# team-v1 · Aufgabe für Coding-Agenten

Diese lokale Aufgabe rekonstruiert einen Teil von PR 7. Die ursprüngliche Entwicklung erfolgte vor der Definition dieses Tests. Wer die frühere Lösung oder die Prüfungen gesehen hat, kann keinen unbeeinflussten Vergleichslauf mehr liefern.

## Auftrag für einen neuen Versuch

> Erweitere die Aufgabenübersicht von MediFlow um ein Team pro Standort. Der Empfang soll Teammitglieder anlegen, umbenennen und entfernen können. Eine Aufgabe kann genau einer Person oder niemandem zugeordnet sein. Beim Löschen einer Person bleiben ihre Aufgaben offen oder erledigt wie zuvor und verlieren nur die Zuordnung. Zeige im Team die Zahl offener Aufgaben. Der Gast darf zugewiesene Aufgaben ansehen. Schütze schreibende Aktionen auch außerhalb der Oberfläche. Bestehende Daten müssen das Update überstehen. Verwende ausschließlich fiktive Daten.

**Startpunkt** ist [PR 6](https://github.com/jonasermert/medi-center-arbeitsprobe/commit/072357ad132dfa59c2c1e42679f679b8166c9af3). Für vergleichbare Lösungen gelten folgende Schnittstellen.

- Nutze die vorhandene `TasksScreen` und `Workspace` in `lib/data/workspace.dart`. Erweitere `PracticeTask` um `int? staffId`.
- Stelle `staffProvider` mit einer Liste von Records `({int id, String name})` bereit. Ergänze `addStaff(name)`, `renameStaff(id, name)`, `removeStaff(id)` und `assign(taskId, staffId)` als asynchrone Methoden. Bei fehlendem Schreibrecht wird `StateError` erwartet.
- Verwende den Testnamen **Nora Demo**, die Beschriftung **Team**, den Tooltip **Aufgabe zuweisen** und den Text **1 offen**. Andere Lösungen mit abweichenden Beschriftungen können technisch funktionieren und trotzdem im Test scheitern.
- Erhalte beide Standorte, die vorhandenen Demoaufgaben und den bisherigen Funktionsumfang. Halte den Testcode beim Erstellen einer Lösung zurück.

## Auswertung

Für jeden Lauf eine frische, isolierte Kopie des Startpunkts verwenden. Vor dem Auftrag Uhrzeit und Agentenkonfiguration festhalten. Den Endzeitpunkt bei Abgabe der Lösung erfassen, vor der externen Prüfung. Nur die geprüften Änderungen aus der abgegebenen Lösung übernehmen. In einer separaten Testumgebung ohne Produktionszugänge die unveränderten Dateien `benchmarks/evaluate.dart` und `app/benchmark/agent_test.dart` aus diesem Benchmark ergänzen. Dann aus dem Repository-Stamm ausführen.

```sh
(cd app && flutter pub get)
dart benchmarks/evaluate.dart
```

Der Auswerter erzeugt `app/build/bench/evaluation.json`. Die vier Funktionsprüfungen decken den Weg von der Zuweisung bis zur Anzeige offener Aufgaben, den Lebenszyklus einer Zuordnung, Standortwechsel und Gastrechte ab. Die beiden Qualitätsprüfungen erfassen statische Analyse und Formatierung von `app/lib`. Alle Prüfungen innerhalb einer Kategorie zählen gleich. Die Rubrik ist bewusst eng. Persistenzmigrationen, Plattform-Builds, Code-Review und Zugänglichkeit werden separat geprüft.

## Fünf unabhängige Versuche

Die Zusammenfassung ist optional. Ein Array mit fünf Einträgen in einer lokalen Datei unter `app/build/bench/` speichern. Pro Eintrag erforderlich sind:

| Feld | Inhalt |
|---|---|
| `id` | Eindeutige Versuchskennung |
| `task` | `team-v1` |
| `starter` | `072357ad132dfa59c2c1e42679f679b8166c9af3` |
| `status` | `complete` oder `infrastructure_error` |
| `startedUtc`, `endedUtc` | ISO-8601-Zeitpunkte mit UTC-Kennung bei abgeschlossenen Versuchen |
| `evaluation` | Inhalt von `evaluation.json` als Objekt bei abgeschlossenen Versuchen |

```sh
dart benchmarks/trials.dart app/build/bench/attempts.json
```

Für diese eine Aufgabe bedeutet `pass@5`, dass mindestens ein Versuch alle Funktionsprüfungen bestanden hat. `pass^5` verlangt alle fünf. Der Auswerter berechnet Mittelwert, Populationsstandardabweichung und mittlere verstrichene Zeit. Infrastrukturfehler zählen nicht als Erfolg und fehlen in den Mittelwerten. Einen Fehler im Lösungscode niemals als Infrastrukturproblem umetikettieren. Bei nicht kompilierbaren Abgaben ist eine manuelle Einordnung nötig, da der lokale Auswerter ohne vollständige Testereignisse keine Punktzahl erzeugt. Die Unabhängigkeit der Versuche muss der Versuchsleiter sicherstellen. Fünf Testläufe derselben Lösung erfüllen diese Voraussetzung nicht.
