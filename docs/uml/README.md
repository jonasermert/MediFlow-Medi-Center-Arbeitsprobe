# Sequenzdiagramme der MediFlow-README

Die acht SVGs verwenden dieselbe blaue Farbpalette im hellen und dunklen GitHub-Design. Jede Grafik hat eine gleichnamige Mermaid-Quelle. `-de` und `-en` kennzeichnen die Sprache. Die [gemeinsame Konfiguration](theme.json) legt Hintergrund, Teilnehmer, Schrift und Linien fest. Die farbigen Abschnitte stehen als `rect` in den Quellen. Grün kennzeichnet eine erfolgreiche Antwort, Rot einen Konflikt, eine Ablehnung oder eine verworfene Antwort.

## Grafiken aktualisieren

Ändere die beiden Sprachfassungen eines Ablaufs gemeinsam. Mit Mermaid CLI 11.12.0 im Suchpfad erzeugst du die Grafiken im Repository-Stamm wie folgt.

```sh
for src in docs/uml/*.mmd; do
  mmdc -i "$src" -o "${src%.mmd}.svg" -c docs/uml/theme.json -b '#0E2D51' -w 1600
done
```

Prüfe die Beschriftungen in der [README](../../README.md#uml-und-code) und übernimm Quellen und Grafiken gemeinsam. Der [Workflow](../../.github/workflows/diagrams.yml) prüft die Verlinkung, das Vorhandensein der SVG-Dateien und die Renderbarkeit der Quellen. Er vergleicht die Bildinhalte nicht.
