# 22. Dezember 2026 · B-04 · #61

Codex hat den vorhandenen Decoder aus dem HTTP-Adapter gelöst und mit synthetischen Antworten geprüft. Zwei Anfragen am gleichen Standort zur gleichen Zeit unterscheiden sich nur in der ID. Der erste Lauf akzeptierte je fünf Antworten mit fremder ID, fehlender ID, falschem ID-Typ und zusätzlichem Feld.

Die Datenbankabfrage liefert die gespeicherte ID im Ergebnis des einzelnen Auftrags. Die App prüft ID, Standort, Zeit, Feldzahl und die Kombination aus Aktion, Statuscode und Zustand. Bei einer Abweichung greift der bestehende Wiederholungsmechanismus. Die Liste belegter Zeiten bleibt unverändert.

Lokal bestanden 210 Decoderfälle und die Shell-Prüfung mit sieben Negativkontrollen. Die Matrix kombiniert zwei Aktionen, drei HTTP-Codes, fünf Zustände und sieben Antwortvarianten. Der HTTP-Test prüft jede Antwort gegen die beim Versand gespeicherte ID. Der Flutter-Test kontrolliert die Vormerkung in Drift und den zweiten Versuch mit derselben ID. Beides in GitHub Actions vor Freigabe prüfen. Eine Geräteabnahme bleibt offen.

Zuerst den Server aktualisieren. Alte Clients tolerieren das neue Feld. Neue Clients halten bei alten Servern Aufträge offen. Bei Problemen die Verteilung stoppen und zuerst die App zurücksetzen, ehe der Server zurückgesetzt wird. Offene Anfragen behalten und keine neuen IDs erzeugen.
