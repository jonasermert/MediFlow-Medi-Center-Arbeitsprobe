# 22. Dezember 2026 · Praxisassistent · #59

Codex hat den internen Dart-Adapter mit synthetischen Handbuchdaten geprüft. Die Gegenprobe simuliert einen Programmierfehler im Adapter. Sie macht keine Aussage darüber, ob ein externes Modell Dart-Objekte ändern könnte.

## Reproduktion und Entscheidung

Im ersten Testlauf konnte der Adapter den Satz zur Postabholung umschreiben und den Treffer Nord durch Mitte ersetzen. Ein überschriebener Satz blieb bei der nächsten Suche im selben Handbuch erhalten. Die Antwortprüfung benutzte dieselben veränderbaren Daten wie der Adapter.

Die Trefferliste für den Adapter, Sätze und Suchbegriffe sind jetzt schreibgeschützt. Die Prüfung vergleicht die vollständigen Antworten und eine erneute Suche mit einem getrennt geladenen Referenzhandbuch. Ein korrektes Zitat bleibt zulässig. Änderungen, gemischte Standorte oder ein ausgelassener Haupttreffer führen zur Anzeige der ursprünglichen Auszüge. Bei unbekanntem Thema bleibt der Adapter unaufgerufen.

## Abnahme

Im Backend bestanden lokal sechs Adapterfälle, 18 Suchfälle samt Zusatzprüfungen, 52 Evaluationsfragen, Editionsprüfung und Abgleich mit der veröffentlichten Fassung. Die Analyse der beiden Dart-Dateien war fehlerfrei. Das App-Format wurde mit Sprachversion 3.8 geprüft. Flutter und die zugehörigen Lints waren lokal nicht installiert. Server- und App-Läufe separat in GitHub Actions prüfen.

Bei falscher Quelle oder veränderter Folgeantwort die Freigabe stoppen. Bis zur Klärung die reine Suche ohne Generator verwenden. Die fachliche Freigabe der Texte und die Bewertung eines Live-Modells bleiben menschliche Aufgaben.
