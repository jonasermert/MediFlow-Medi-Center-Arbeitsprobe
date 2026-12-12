# Wie schnell entstand MediFlow?

**1 Stunde, 11 Minuten und 39 Sekunden** vergingen vom ersten Eintrag der GitHub-Historie bis zum Merge von PR 7. Vom [ersten Flutter-Commit](https://github.com/jonasermert/medi-center-arbeitsprobe/commit/809419be5c0647b1cb3943c0cc1d35ca4c9d79e0) um 07:44:30 Uhr bis zum gleichen Ziel waren es **1 Stunde, 9 Minuten und 49 Sekunden**.

Beide Angaben messen verstrichene Zeit am 12. Dezember 2026 in Berlin. Die Planung im Chat und lokale Arbeiten vor dem ersten Commit fehlen. Tests, Korrekturen und Wartezeiten innerhalb des Zeitraums zählen mit. Parallel ausgeführte Arbeiten werden nicht addiert. Git liefert weder die aktive Arbeitszeit von Jonas noch die Rechenzeit der Agenten.

## Was bis dahin im Hauptzweig angekommen war

| Ereignis | Berlin (MEZ) | Seit Beginn | Inhalt |
|---|---:|---:|---|
| [Initialer Commit](https://github.com/jonasermert/medi-center-arbeitsprobe/commit/52e5b07c54a44de9fb21ea1442477e4cf7c214d1) | 07:42:40 | 00:00:00 | Repository |
| [PR 1](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/1) | 07:44:41 | 00:02:01 | Umfang und Projektstruktur |
| [PR 2](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/2) | 07:45:50 | 00:03:10 | Erste Warteliste mit Undo |
| [PR 3](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/3) | 07:50:18 | 00:07:38 | Material-Imports korrigiert |
| [PR 4](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/4) | 07:54:12 | 00:11:32 | Übersicht, Patientenkartei und Drift |
| [PR 5](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/5) | 07:57:26 | 00:14:46 | Analyse und Dokumentation |
| [PR 6](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/6) | 08:13:30 | 00:30:50 | Android, iOS, Standorte, Rollen, Termine und Aufgaben |
| [PR 7](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/7) | 08:54:19 | 01:11:39 | Team, Historie, Statistiken, Erinnerungen und separater Demo-Dienst |

Die Meilensteine zeigen Merge-Zeitpunkte. Der erste Merge einer Funktion ist kein Nachweis einer fehlerfreien Version. So wurde der Importfehler aus PR 2 in PR 3 korrigiert. Der Hauptzweig umfasst am Stichtag sieben Merge-Commits und 18 weitere Commits einschließlich Initialisierung.

## Wie lange dauerte ein Build?

Der [abschließende Workflow von PR 7](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/runs/48949000658) lief für den Stand `1de9b6b`. Gemessen wurde vom Beginn des jeweiligen Flutter-Befehls im Job-Protokoll bis zur ersten Erfolgsmeldung mit Ausgabedatei. Checkout, SDK-Installation und Cache-Nachbereitung sind ausgeschlossen.

| Build | Beginn (UTC) | Ausgabedatei gemeldet (UTC) | Dauer |
|---|---:|---:|---:|
| [Android Debug-APK](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/runs/48949000658/job/150551491182) | 07:50:25,036 | 07:55:23,888 | 4 min 58,9 s |
| [iOS-Simulator](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/runs/48949000658/job/150551491191) | 07:50:04,959 | 07:50:52,750 | 47,8 s |

Die beiden Jobs liefen parallel auf unterschiedlichen Rechnern. Es handelt sich um einzelne Beobachtungen. Die Android-Ausgabedatei wurde erst nach dem Merge gemeldet. Die Build-Dauer lässt sich daher weder zur obigen Zeit addieren noch vollständig davon abziehen.

## Reproduktion

Im vollständigen Git-Checkout aus dem Repository-Stamm ausführen.

```sh
dart benchmarks/timeline.dart
dart benchmarks/timeline.dart HEAD
```

Der erste Aufruf prüft den festen Stichtag von PR 7. Der zweite verwendet den aktuellen Commit. Die Datei `app/build/bench/timeline.json` enthält den zuletzt gewählten Stand. Das Skript verwendet Git-Committer-Zeitstempel in UTC, den ersten Vorfahren auf der Hauptlinie und die erste Aufnahme von `app/lib/main.dart`. Für die Tabelle wurden zusätzlich die GitHub-Mergezeitpunkte ausgewertet. Änderungen durch eine umgeschriebene Historie können diese Auswertung ungültig machen.
