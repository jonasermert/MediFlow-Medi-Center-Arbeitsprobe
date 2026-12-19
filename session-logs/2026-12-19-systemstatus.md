# Systemstatus · 19. Dezember 2026

Codex hat den Footer in beiden Anmeldungen, der Gastansicht und der Praxisübersicht ergänzt. Die Seite prüft App-Ressourcen, bei erlaubtem Zugriff SQLite und in der Server-Demo zusätzlich Serverpod und PostgreSQL. GET /api/health verwendet SELECT 1 und liefert nur Dienstkennung und Datenbankstatus. Keine Sitzungsdaten und keine Schemaänderung.

Riverpod hält bis zu 90 Stichproben im Arbeitsspeicher. Bei nicht erreichbarer API bleibt PostgreSQL unbekannt. Die Quote berücksichtigt nur vorhandene Ergebnisse. Die Seite prüft beim Öffnen, manuell und minütlich bis zum Schließen.

Geprüft mit Flutter 3.50.3 in einer temporären Arbeitskopie mit offline aufgelösten Paketen, dem festgelegten Jonas-Theme-Commit als lokaler Abhängigkeit und System-SQLite. Keine Änderungen an den Abhängigkeiten im PR. Formatprüfung, Flutter-Analyse und Backend-Analyse ohne Befund. 73 Tests aus 13 Dateien bestanden, darunter sechs neue Tests für die lokale Prüfung, Fehlerzustände, Verlauf und Navigation auf zwei Breiten. Diff auf fachfremde Änderungen und sensible Daten geprüft.

Offen bleibt der Integrationstest mit laufendem Serverpod und PostgreSQL. Nach Backend-Neustart in der Server-Demo die Erreichbarkeit prüfen, den Dienst stoppen und wieder starten. Bei manueller Aktualisierung sollten Störung und Behebung erscheinen.
