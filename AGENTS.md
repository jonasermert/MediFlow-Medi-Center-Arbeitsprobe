# MediFlow contributor instructions

Keep this work sample private. Use synthetic data only. Do not copy correspondence, tokens, local paths or patient information into logs or commits.

1. Read the current scope in README.md and docs/architecture/architecture.md. Identify a concrete test scenario and the files you own.
2. Keep Flutter UI, Riverpod state and Drift persistence separate. Use bound SQL parameters. Add a migration and a reopen test for schema changes.
3. Run flutter pub get, dart format lib test, flutter analyze and flutter test from app/. Report unavailable checks honestly.
4. Review the diff for accidental data and unrelated changes. Record the session, decisions and outstanding checks under session-logs/.
5. Open a focused pull request. Leave merging and publication to Jonas unless explicitly requested.

Roles in agents/ are proposed responsibilities. Only record participants that actually worked on the change.

For a focused task, use the [AI workflow](docs/development/ai-workflow.md), [domain glossary](docs/architecture/glossary.md) and [test guide](docs/testing/testing.md) (German).

## Commit attribution

When Codex contributes to a change, add the following trailer once at the end of the commit message, separated from the body by a blank line. Preserve it when preparing a squash commit. Omit it for work completed without Codex.

```text
Co-authored-by: Codex <267193182+codex@users.noreply.github.com>
```
