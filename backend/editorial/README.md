# Handbuch freigeben

Die Redaktion bearbeitet die [Versionshistorie](versions.json). Nur die [freigegebene Ausgabe](../knowledge/handbook.json) gelangt ins Server-Image. Der Importstand trägt die synthetischen Kürzel `demo-import` und `demo-baseline`. Sie kennzeichnen die vorhandenen Beispielinhalte.

## Beispiel für eine Änderung

Im Verzeichnis `backend` einen Entwurf anlegen.

```bash
dart tool/handbook/handbook_edit.dart draft M-02 redaktion
```

Im letzten Eintrag der Historie ausschließlich `content` des Entwurfs bearbeiten. Den Abschnittsschlüssel beibehalten, den fachlichen Stand in `revision` als Kalenderdatum angeben und Inhalt, Standort und Rollenfreigabe prüfen. Die bisherige Ausgabe bleibt aktiv. Den Entwurf und den Diff in einem PR vorlegen.

Eine zweite Person prüft die Änderung und gibt sie mit einem eigenen Kürzel frei.

```bash
dart tool/handbook/handbook_edit.dart approve M-02 pruefung
dart tool/handbook/handbook_edit.dart check
dart tool/handbook/check_editions.dart
dart tool/handbook/evaluate_handbook.dart
```

Der Vorgänger erhält den Status `outdated`. Eine falsche Angabe ohne Ersatz lässt sich sofort mit `dart tool/handbook/handbook_edit.dart retire M-02 pruefung` zurückziehen. Nach dem nächsten Server-Build fehlt sie in der Suche. Eine zurückgezogene Version bleibt in der Historie sichtbar. Eine neue Fassung braucht erneut Entwurf und Freigabe. Bei beabsichtigten inhaltlichen Änderungen müssen die Sollwerte der Fragen und gegebenenfalls die Präsentationsbeispiele separat geprüft werden.

Beide JSON-Dateien gemeinsam einchecken. Der Build vergleicht den veröffentlichten Text mit der Historie. Die App zeigt Version und fachlichen Stand im Quellenbereich. Vorhandene Antworten in einer laufenden Ansicht sind Momentaufnahmen.

Die Kürzel verhindern versehentliche Selbstfreigaben im Werkzeug. Sie authentifizieren keine Personen. Für verbindliche Freigaben müssen Repository-Rechte und unabhängige PR-Reviews das Bearbeiten der Historie absichern.
