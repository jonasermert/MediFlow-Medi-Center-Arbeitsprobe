# MediFlow Bench

**Wie viel Zeit verging bis zur Arbeitsprobe?** Vom ersten Repository-Commit bis zum Merge von PR 7 waren es **1 h 11 min 39 s**. Die [Zeitleiste](HISTORY.md) zeigt alle sieben Meilensteine, zwei Build-Zeiten und die Grenzen der Messung.

**Was kann die fertige App?** Die folgenden Tests bewerten einen konkreten Entwicklungsauftrag und messen die Laufzeit ausgewählter Abläufe. Der [erste Messlauf](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/runs/48949947581) und seine [Kennzahlen](baseline.json) bleiben als Ausgangspunkt erhalten. Jeder neue Lauf hat eine eigene Zusammenfassung und JSON-Artefakte unter [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml).

## 1 · Wie gut wurde eine Aufgabe gelöst?

Die [Aufgabe team-v1](TASK.md) basiert auf der Teamverwaltung aus PR 7. Wir haben die bestehende Lösung nachträglich geprüft. Der erste Lauf fand Folgendes.

| Kategorie | Auswertung | Ergebnis |
|---|---|---:|
| Funktion · 65 % | Zuweisung über die UI, Lebenszyklus, Standorte, Gastrechte | 4/4 |
| Codequalität · 35 % | Analyse ohne Meldungen, einheitliche Formatierung | 1/2 |
| Gewichtetes Ergebnis | 0,65 × 1 + 0,35 × 0,5 | **82,5/100** |

Das erste Ergebnis machte drei Formatierungsabweichungen sichtbar. Der Korrektur-Commit verwendet die im Paket deklarierte Dart-Sprachversion 3.8. Die erneute Auswertung steht in den Actions-Ergebnissen. Eine höhere Punktzahl nach einer Formatkorrektur bedeutet keine Beschleunigung der App.

Das Verfahren orientiert sich am [Flutter-Bench-Artikel](https://flutter.dev/blog/introducing-flutter-bench) und der [veröffentlichten Methodik](https://flutter.dev/flutterbench/methodology). Flutter Bench bewertet Coding-Agenten und hält Originalaufgaben und Auswerter privat. MediFlow verwendet eigene, sichtbare Kriterien und keine externen Modellbewertungen. Der Wert gilt nur für diese Aufgabe. Es gibt weder einen offiziellen Rang noch einen Qualitätsnachweis für die gesamte App.

Nur vier bestandene Funktionsprüfungen zählen als funktionaler Erfolg. Übersprungene Prüfungen zählen nicht. Fehlen Testereignisse, bricht der Auswerter ohne Ergebnis ab. Der Selbsttest deckt unter anderem Teilerfolge, fehlende Ereignisse und doppelte Versuchskennungen ab. Für echte Wiederholungsversuche gibt es einen [Fünfervergleich](TASK.md). Für den bisherigen Stand fehlen unabhängige Agentenversuche sowie belastbare Token-, Kosten- und Arbeitszeitdaten.

## 2 · Wie schnell arbeitet die lokale Datenhaltung?

Erster Lauf mit Flutter 3.50.3 auf Ubuntu 24.04 in `flutter test`, mit echten temporären SQLite-Dateien und einem Drift-Hintergrundisolat. Werte in Millisekunden. P95 bezeichnet den Wert an Position 95 der 100 aufsteigend sortierten Messungen.

| Vorgang | Median | P95 |
|---|---:|---:|
| 1.000 Profile laden, sortieren und in Dart-Records umwandeln | 0,935 | 1,408 |
| Ticket A12 aufrufen und Zustand speichern | 0,802 | 1,080 |
| Termin in freiem Zeitfenster buchen | 1,264 | 2,138 |
| Doppelbuchung zurückweisen | 1,188 | 1,852 |

Fünf Durchgänge starten jeweils mit einer neuen Datei. Auf fünf Aufwärmrunden folgen 20 gemessene Wiederholungen pro Vorgang und Datei. Die Stoppuhr erfasst den Aufruf bis zum Abschluss des Future. Datenaufbau, Ergebnisprüfung, Undo und das Freigeben des Zeitfensters liegen außerhalb der Messung. Die Ticket- und Buchungstests verwenden die App-Controller und Dienste. Die Profilabfrage ruft die Datenbank direkt auf. Kein Wert misst die Zeit bis zur sichtbaren Bildschirmaktualisierung.

Die fünf Datenbankdurchgänge sind Wiederholungen derselben Implementierung. Sie liefern keine Aussage über fünf unabhängige Coding-Agenten. Geteilte CI-Rechner, Dateisystem und Caches können stark schwanken. Daher gibt es keine willkürliche Laufzeitgrenze.

## 3 · Wie flüssig scrollt die Patientenliste?

Der [Profiltest](../app/integration_test/scroll_test.dart) rendert die echte Patientenansicht mit 1.000 vorbereiteten Aliasen. Nach zwei Aufwärmgesten zeichnet Flutter fünf Wischbewegungen mit `watchPerformance` auf. Die Datenbank ist für diese Messung ausgeklammert.

| Erster Linux-Lauf unter Xvfb · 132 Frames | Mittel | P90 | P99 | Budget verfehlt |
|---|---:|---:|---:|---:|
| Frame-Aufbau | 0,910 ms | 1,535 ms | 13,197 ms | 1 |
| Rasterisierung | 47,612 ms | 49,654 ms | 62,360 ms | 132 |

Die Rasterisierung verfehlte im ersten Lauf durchgehend das Flutter-Budget. Für eine Aussage zur mobilen Darstellung muss dieselbe Szene auf einem physischen Gerät laufen. Der virtuelle Linux-Bildschirm und die Grafikpipeline eines Smartphones unterscheiden sich. Die beiden Stufen können parallel laufen und lassen sich nicht zu einer FPS-Zahl addieren.

### Vergleich mit der Kartei aus PR 8

Bei Änderungen an der Kartei oder am Scrolltest und bei einem manuellen Start des Workflows prüft [scroll.sh](scroll.sh) zwei Versionen im selben CI-Job. Der Vergleich verwendet den [Merge von PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/commit/91b04b387af4a506e703f015848ff509540b7eee) und den aktuellen Stand. Beide verwenden das aktuelle Testskript, dasselbe Flutter-SDK, dieselbe Paketauflösung und ein Testfenster von 390 × 640 logischen Pixeln. In der temporären Kopie von PR 8 ersetzt das Skript dazu auch die Paketdefinition durch die aktuelle `pubspec.yaml` und erzwingt die zugehörige `pubspec.lock`. Der Dart-Code der damaligen App bleibt unverändert. Die Reihenfolge ist alt, neu, neu, alt. Bei anderen Änderungen misst der Job nur die aktuelle Fassung.

Die [ersten vier Messungen](../session-logs/2026-12-12/2026-12-12-06.md) zeigen die Zeit pro Frame und wie oft Flutter das Rasterbudget verfehlt hat. Vergleiche die Versionen innerhalb eines Jobs. Der ursprüngliche Linux-Lauf oben verwendete eine andere Fenstergröße. Der Test auf einem echten Gerät nutzt weiterhin die verfügbare Displayfläche.

## Ausführen

Aus dem Repository-Stamm mit Flutter 3.50.3, vollständigem Git-Checkout und einem beschreibbaren temporären Verzeichnis starten.

```sh
(cd app && flutter pub get)
dart benchmarks/check.dart
dart benchmarks/timeline.dart
(cd app && flutter test --no-pub --reporter expanded benchmark/runtime_test.dart)
dart benchmarks/evaluate.dart
dart benchmarks/report.dart
```

Die Dateien liegen in `app/build/bench/`. Die CI archiviert die Rohzeiten in Mikrosekunden, Auswertung, SDK-Version, Commit und aufgelöste Pakete im Artefakt `mediflow-results`. Das Scrollprofil steht getrennt in `mediflow-scroll-linux`. Bei künftigen Vergleichen bitte auch die SDK-Version und die Paketauflösung prüfen.

### Physisches Smartphone oder Foldable

In IntelliJ IDEA im Terminal aus dem Repository-Stamm starten. Bei mehreren Geräten `-d` mit der Geräte-ID aus `flutter devices` ergänzen.

```sh
cd app
flutter devices
flutter drive --profile --driver=test_driver/bench.dart --target=integration_test/scroll_test.dart
```

Auf einem Foldable jeweils drei Läufe mit geschlossenem und geöffnetem Display durchführen. Den Bildschirm während eines Laufs unverändert lassen. Nach jedem Lauf `build/bench/scroll.json` unter einem eigenen Namen sichern. Modell, Bildwiederholrate, Betriebssystem und Energiesparmodus festhalten. Nur Werte derselben Konfiguration direkt vergleichen. Die [Flutter-Anleitung zum Profiling](https://docs.flutter.dev/cookbook/testing/integration/profiling) erläutert den Unterschied zwischen Profiling und Debugging.

### Lokale Referenz vom 12. Dezember 2026

Linux x64, Flutter-Testmodus, Dart 3.14.2, fünf Durchläufe mit je fünf Aufwärmrunden und 20 Messungen je Vorgang. Die Werte beschreiben den lokalen SQLite-Test. Für Vergleiche beide Revisionen unter gleichen Bedingungen messen.

| Vorgang | Median in ms | p95 in ms |
|---|---:|---:|
| 1.000 Profile lesen | 2,052 | 3,540 |
| Aufrufen | 1,120 | 2,176 |
| Buchen | 3,301 | 7,575 |
| Doppelbuchung ablehnen | 1,775 | 3,332 |
