# 23. Dezember 2026 · Projektwissen für KI-Aufträge

Jonas Ermert beauftragte die Ergänzung der Projektdokumentation einschließlich Glossar, Commits und Pull Request. OpenAI Codex erstellte die Dokumente und prüfte den Diff. Eine unabhängige Prüfung steht aus.

Der erste Commit (46a967f) trennt [Fachbegriffe](../../docs/architecture/glossary.md), [Arbeitsablauf](../../docs/development/ai-workflow.md) und [Testauswahl](../../docs/testing/testing.md). Der zweite verlinkt die Dokumente aus beiden README-Sprachabschnitten und AGENTS.md. Die vorhandenen Projektregeln bleiben maßgeblich.

Als Beispiel dient W-02. Die Berliner Uhrzeiten im Auftrag wurden mit den UTC-Werten im Test verglichen. An der Startgrenze scheitert die Annahme und die zweite Anfrage bleibt wartend. Das ist ein Abgleich mit dem Testtext.

Ein lokaler Python-Check prüfte die neuen relativen Links und Markdown-Ziele sowie unveränderte Codeblöcke in README und AGENTS.md. Ein absichtlich fehlendes Ziel löste im Prüfskript den erwarteten Fehler aus. Die Prüfung umfasst keine externen URLs.

Flutter und Dart waren lokal nicht installiert. Paketauflösung, Formatierung, Analyse, Flutter-Tests und der Dart-Abgleich der README blieben lokal offen. Vor Freigabe den GitHub-Lauf und die fachlichen Aussagen prüfen. Die Änderung betrifft ausschließlich Markdown.
