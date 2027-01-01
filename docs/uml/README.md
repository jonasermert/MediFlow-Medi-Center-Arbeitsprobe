# Diagramme der MediFlow-Dokumentation

Das [Handbuch](../manual.md#uml-und-code) bindet jedes Diagramm als SVG mit weißer Zeichenfläche ein. So bleibt die Darstellung auch im dunklen GitHub-Design gleich. Der Link unter jedem Bild öffnet die zugehörige Mermaid-Quelle. Die Endungen `-de` und `-en` kennzeichnen die Sprache.

- Die [Farbkonfiguration](theme.json) verwendet weiße Schrift auf blauen, grünen und roten Kästchen. Pfeile und freistehender Text sind dunkel.
- In Sequenzdiagrammen kennzeichnet ein Kommentar `%% success` oder `%% failure` unmittelbar vor einer Nachricht das Ergebnis. Der [Renderer](render.cjs) hinterlegt nur den Text dieser Nachricht. Die markierte Nachricht muss im jeweiligen Diagramm eindeutig sein.
- Bei ER-Diagrammen färbt der Renderer die Attributzeilen abwechselnd in zwei Blautönen, damit die weißen Spaltennamen lesbar bleiben. `PK` steht für Primärschlüssel, `FK` für Fremdschlüssel und `UK` für einen weiteren eindeutigen Schlüssel.
- In den übrigen Diagrammen stehen die Farben bei den Knoten in den Mermaid-Quellen. Alle Ergebnisse sind auch durch Text erkennbar.

## SVG-Dateien aktualisieren

Ändere die betreffenden Sprachfassungen gemeinsam. Die folgenden Befehle verwenden Node.js und installieren die Werkzeuge in einem temporären Verzeichnis. Starte sie im Repository-Stamm mit Bash oder Zsh. Für die Flutter-App werden diese Werkzeuge nicht benötigt.

```sh
tools_dir=$(mktemp -d)
npm install --prefix "$tools_dir" --ignore-scripts mermaid@11.12.0 playwright@1.62.1 svgo@4.0.0
"$tools_dir/node_modules/.bin/playwright" install chromium
NODE_PATH="$tools_dir/node_modules" node docs/uml/render.cjs
```

Wenn Chromium bereits installiert ist, kannst du statt des Installationsschritts die Umgebungsvariable `CHROMIUM_PATH` auf die ausführbare Datei setzen.

Prüfe die Beschriftungen und Linien in den neu erzeugten Bildern. Übernimm die Quellen und die zugehörigen SVGs gemeinsam. Der [Workflow](../../.github/workflows/diagrams.yml) prüft die Verlinkung, den weißen Hintergrund und die Renderbarkeit der Mermaid-Quellen. Die Sichtprüfung bleibt ein eigener Schritt.
