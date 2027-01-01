# Praxiszeit und Testmatrix

Die App speichert Zeitpunkte als Millisekunden seit der Unix-Epoche. Sie ermittelt Kalenderdaten und Wochentermine in Europe/Berlin. Nur der Datumspicker liefert reine Kalenderfelder. Für die Serveranfrage bleibt der lokale Schlüssel ohne Geräteoffset erhalten.

| Situation | Erwartung in Nürnberg |
|---|---|
| 29.03.2026 | Der Tag reicht von 28.03. 23:00 UTC bis 29.03. 22:00 UTC. Um 06:00 UTC beginnt der erste Termin. |
| 25.10.2026 | Von 24.10. 22:00 UTC bis 25.10. 23:00 UTC vergehen 25 Stunden. Der erste Termin beginnt um 07:00 UTC. |
| Mitternacht | Untergrenze inklusive, Obergrenze exklusiv. Der letzte Millisekundenwert vor dem Folgetag gehört noch zum gewählten Tag. |
| Offener Kalender | Heute wechselt um Mitternacht. Ein bewusst ausgewählter Tag bleibt stehen. |
| Vergangene Zeit | Ab der exakten Startzeit verschwindet das Angebot. Der Schreibpfad prüft die Zeit erneut. Stornierungen bleiben möglich. |
| Andere Gerätezone | 01.07.2026 um 06:00 UTC ist der 1. Juli um 08:00 Uhr in der Praxis. In Los Angeles ist noch der 30. Juni. |
| Belegung und Schließtage | Bereits belegte Plätze, gesperrte Daten und unvollständige letzte Zeitfenster werden ausgeschlossen. |
| Wöchentliche Serie | Die lokale Uhrzeit bleibt beim Wechsel der Sommerzeit gleich. |

## Fachlicher Umfang

Der Server akzeptiert pro Standort genau eine Reservierung je halber Stunde von 08:00 bis 18:00 Uhr. Im lokalen Teamkalender sind Mitarbeitende eigenständige Ressourcen. Ein 60-Minuten-Termin belegt zwei aufeinanderfolgende halbe Stunden. Öffnungszeiten, Slotlänge und Schließtage liegen in [BookingSchedule](../../app/lib/domain/booking_schedule.dart). Die Demo sperrt keine gesetzlichen Feiertage. Ein gesonderter Testplan verwendet einen Schließtag und 45 Minuten. Die fiktiven Empfangszeiten im Handbuch sind unabhängig vom Buchungsraster.

Bestehende Zeitstempel werden unverändert gelesen. Eine ursprünglich falsch eingestellte Uhr lässt sich daraus nicht rekonstruieren. Offline ist die Geräteuhr maßgeblich. Der Server prüft seine eigene Uhr vor der Bestätigung. Die Zeitregeln selbst benötigen keine Migration. Das [lokale Schema](../../app/lib/data/practice.dart) steht seit den Erweiterungen für [Besuche](../../app/test/waiting_room/visits_test.dart) und [Schichtübergaben](../../app/test/team/handover_test.dart) auf Version 13. Für künftige Schemaänderungen gehört ein Test mit vorhandener Datenbank, Upgrade, Schließen und erneutem Lesen zur Migration.

Zur [Barrierefreiheit des Kalenders](../testing/calendar-accessibility.md) gehören zusätzliche Prüfungen für Screenreader, Tastatur und Schriftvergrößerung.

## Reproduzieren

Im Verzeichnis `app` mit installiertem Flutter ausführen.

```bash
flutter pub get
for zone in UTC Europe/Berlin America/Los_Angeles Asia/Tokyo; do
  TZ="$zone" flutter test --no-pub --dart-define="TEST_DEVICE_TZ=$zone" \
    test/appointments/booking_time_test.dart test/appointments/calendar_test.dart test/appointments/reservations_test.dart \
    test/appointments/appointment_duration_test.dart test/appointments/appointment_series_test.dart test/appointments/staff_appointments_test.dart || exit 1
done
```

Der [Grenzfalltest](../../app/test/appointments/booking_time_test.dart) prüft den Geräteoffset im Januar und Juli. So fällt auf, wenn ein Runner die Umgebungsvariable ignoriert.
