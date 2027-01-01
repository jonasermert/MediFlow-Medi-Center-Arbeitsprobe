# Barrierefreiheit im Terminkalender

## Automatisierte Prüfung

Im Verzeichnis `app` die Tests mit den regulären Abhängigkeiten ausführen.

```bash
flutter pub get
flutter test test/appointments/calendar_controls_test.dart test/appointments/calendar_screen_accessibility_test.dart test/appointments/calendar_test.dart test/appointments/booking_time_test.dart
```

[Die Tagesnavigation und die Zeitauswahl](../../app/lib/features/appointments/calendar_controls.dart) behalten beim Umbruch die Reihenfolge der Elemente. Die Pfeile nennen den Zieltag, der mittlere Button das gewählte Datum. Nach dem Schließen des Datumspickers geht der Fokus zum Datum zurück. Das Schließen der Buchung führt zurück zu **Termin anlegen**, sofern der Button weiterhin aktiv ist.

Bei 320 logischen Pixeln Breite und doppelter Schriftgröße prüfen die [Tests der Bedienelemente](../../app/test/appointments/calendar_controls_test.dart) Tastaturbedienung, Auswahlstatus im Semantikbaum, den Zeitbereich für 30 und 60 Minuten und die Ansage vorläufiger Zeiten. Der [Test des Kalenders](../../app/test/appointments/calendar_screen_accessibility_test.dart) wechselt den Standort, öffnet eine Buchung und prüft nach dem Abbrechen den Fokus und die Terminkarte.

## Geräteprüfung

| Plattform | Gerät und Version | Ergebnis |
|---|---|---|
| iOS mit VoiceOver | Noch kein Gerät geprüft | Offen |
| Android mit TalkBack | Noch kein Gerät geprüft | Offen |

Je Plattform zuerst mit Standardschrift und dann mit stark vergrößerter Systemschrift im Hochformat testen. Die lokale Demo mit der Rolle Praxisleitung verwenden. Für die Serverfälle ein synthetisches Leitungskonto anmelden. Nur fiktive Daten verwenden.

| Schritt | Erwartung |
|---|---|
| Heute, vorherigen und nächsten Tag ansteuern | Aktion und deutsches Zieldatum mit Wochentag sind verständlich. Beim Blättern bleibt der Fokus auf der Aktion. |
| Datumsauswahl öffnen, abbrechen und dann einen anderen Tag bestätigen | Der Fokus kehrt zur Datumsauswahl zurück. Das angezeigte und gesprochene Datum stimmen überein. |
| Von Mitte nach Nord wechseln | Standort, Kalendertag und Auswahl sind erkennbar. Im Serverbetrieb wird die Anzahl freier Startzeiten je Standort vorgelesen. |
| Lokal 60 Minuten wählen und anschließend 08:00 auswählen | Der Zeitbereich endet um 09:00 Uhr. Der ausgewählte Zustand ist hörbar. Belegte Zeiten fehlen. |
| Im Serverbetrieb erneut testen, auch ohne Verbindung | Das Raster beträgt 30 Minuten. Während der Prüfung sind Zeiten gesperrt. Offline-Angebote werden als vorläufig bezeichnet. |
| Mit geöffneter Tastatur eine Zeit wählen und abbrechen | Kein Inhalt überlappt. Eingabe, Startzeiten und Aktionen sind erreichbar. Der Fokus kehrt zu Termin anlegen zurück. |
| Termin speichern und Statusverlauf öffnen | Karte und Bedienelemente sind vollständig erreichbar. Beginn und Ende sowie Status bleiben bei großer Schrift verständlich. |

Pro Gerät Betriebssystem, App-Commit, Schriftgröße, Schritte und beobachtete Abweichungen ergänzen. Ein bestandener Semantiktest bestätigt die Flutter-Daten. Aussprache und tatsächliches Wischverhalten müssen auf dem jeweiligen Gerät geprüft werden.
