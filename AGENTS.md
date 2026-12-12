# MediFlow contributor instructions

Keep this work sample private. Use synthetic data only. Do not copy correspondence, tokens, local paths or patient information into logs or commits.

1. Read the current scope in README.md and docs/architecture.md. Identify a concrete test scenario and the files you own.
2. Keep Flutter UI, Riverpod state and Drift persistence separate. Use bound SQL parameters. Add a migration and a reopen test for schema changes.
3. Run flutter pub get, dart format lib test, flutter analyze and flutter test from app/. Report unavailable checks honestly.
4. Review the diff for accidental data and unrelated changes. Record the session, decisions and outstanding checks under session-logs/.
5. Open a focused pull request. Leave merging and publication to Jonas unless explicitly requested.

Roles in agents/ are proposed responsibilities. Only record participants that actually worked on the change.
