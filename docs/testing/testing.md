# Prüfungen nach Änderungsbereich

Lege vor der Änderung einen beobachtbaren Sollwert und eine Gegenprobe fest. Die [fachlichen Prüffälle](../manual.md#qualitätssicherung-der-terminvergabe) liefern die Erwartungen. Die Tabelle zeigt, wo man sie prüfen kann.

## Gezielt beginnen

Im Verzeichnis `app/` zuerst `flutter pub get` ausführen. Für einen einzelnen Test die verlinkte Datei relativ zu `app/` angeben, zum Beispiel `flutter test --no-pub test/appointments/waitlist_deadline_test.dart`.

| Änderung | Hauptfall und Gegenprobe | Testauswahl |
| --- | --- | --- |
| Termin-Warteliste | W-02 erlaubt die Annahme 1 ms vor Ablauf. Genau an der Grenze und 1 ms danach muss sie scheitern. Bei Terminbeginn darf kein Folgeangebot entstehen. | [Fristen](../../app/test/appointments/waitlist_deadline_test.dart), [Speicherung](../../app/test/appointments/reservations_test.dart) |
| Reservierung | B-02 verwendet nach einem Timeout erneut A. B-03 wechselt für die Ersatzzeit auf B. B-04 verwirft eine Antwort mit falscher ID auch bei passender Zeit und passendem Standort. | [Reservierungen](../../app/test/appointments/reservations_test.dart), [Antwortprüfung](../../tool/check_booking_reply.dart) |
| Kalender | Eine Serie behält ihre Berliner Uhrzeit. Ein Konflikt in einer Wiederholung darf keine Teilserie hinterlassen. | [Serie](../../app/test/appointments/appointment_series_test.dart), [Zeitzonenmatrix](../architecture/booking-time.md), [Bedienbarkeit](calendar-accessibility.md) |
| Wartezimmer | Nach Offline-Änderung und Neustart bleibt die Arbeit erhalten. Eine veraltete Antwort darf eine neuere lokale Änderung nicht überschreiben. | [Ticketabgleich](../../app/test/waiting_room/queue_sync_test.dart) |
| Check-in und Übergabe | Ein aktiver Besuch sperrt einen zweiten Check-in desselben Profils. Bei einer geänderten Datenlage muss die Übergabe erneut geprüft werden. | [Besuche](../../app/test/waiting_room/visits_test.dart), [Abgleich](../../app/test/waiting_room/visit_sync_test.dart), [Übergabe](../../app/test/team/handover_test.dart) |
| Sitzung und Praxisassistent | Eine belegte Antwort gehört zum aktiven Standort. Nach Standortwechsel darf eine alte Antwort dort nicht erscheinen. | [Sitzung](../../app/test/auth/session_test.dart), [Assistent](../../app/test/assistant/assistant_test.dart) |

## Was braucht eine eigene Prüfung?

- **Konkurrenz B-01.** Der [Präsentationsmodus](../../app/test/presentation/presentation_test.dart) simuliert einen Konflikt. Für den Nachweis der Datenbanksperre den [lokalen Server](../../backend/README.md) mit isolierten Testdaten verwenden und die [parallelen HTTP-Anfragen](../../backend/tool/checks/check_reservations.sh) prüfen. Erwartet sind einmal HTTP 200, einmal 409 und nach erneutem Lesen genau eine Belegung.
- **Migration.** Einen Datenbestand mit dem vorherigen Schema öffnen, migrieren, schließen und erneut öffnen. IDs und fachliche Verknüpfungen mit dem Ausgangsbestand vergleichen. Eine frisch erzeugte In-Memory-Datenbank deckt diesen Weg allein nicht ab.
- **Gerät.** Die [Widgettests für Erinnerungen](../../app/test/team/reminders_test.dart) prüfen die Anzeige. Eine tatsächliche Benachrichtigung und die Wiederherstellung nach Android-Neustart separat am Gerät prüfen.

## Vor dem Pull Request

Die [Projektvorgaben](../../AGENTS.md) gelten auch nach einem gezielten Test. Für eine reine Formatprüfung verwendet die [Flutter-CI](../../.github/workflows/flutter.yml) folgende Befehle ab Projektstamm.

```bash
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Zusätzliche Prüfungen ab Projektstamm je nach Änderung ausführen.

- `dart tool/check_readme.dart` vergleicht die deutschen und englischen Codeauszüge mit dem Quellcode. Relative Links zusätzlich prüfen.
- `dart tool/check_booking_reply.dart` prüft gültige und fehlerhafte Reservierungsantworten.
- `bash tool/check_waitlist_mutation.sh` prüft nach `flutter pub get` in einer temporären Kopie, ob W-02 eine absichtlich falsche Frist erkennt. Ein Buildfehler zählt dabei als fehlgeschlagene Prüfung.

Im [PR](../../.github/pull_request_template.md) pro geprüftem Commit Umgebung, Befehl, Soll, Ist und offene Geräte- oder Serverprüfungen angeben. Historische Ergebnisse im [Session-Log](../../session-logs/) gelten nur für den dort geprüften Stand.

## Tests mit Server

Die fünf Szenarien unter [app/test/server](../../app/test/server/) verwenden eine eigene, entbehrliche [Server-Demo](../../backend/README.md). Sie heißen `*_scenario.dart`, damit ein normales `flutter test` ohne Server läuft. Für einen gezielten Lauf nach der Einrichtung in `app/`:

```sh
flutter test --dart-define=MEDIFLOW_SYNC=true test/server/server_sync_scenario.dart
```

[Historische Vergleichsbilder](golden-diffs/) dokumentieren eine frühere Abweichung. Das aktuelle Referenzbild für den Diagrammtest liegt in [app/test/goldens](../../app/test/goldens/charts.png).
