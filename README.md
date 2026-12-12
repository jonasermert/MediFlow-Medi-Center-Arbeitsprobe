# MediFlow Mobile · Medic-Center Nürnberg

Private Flutter work sample for the Medic-Center Nürnberg application process. This independent prototype explores a fictional reception workflow. It is not affiliated with Medic-Center and is unsuitable for clinical use.

## Two-minute walkthrough

1. Open **Praxisübersicht**. A new database starts with two waiting tickets, one called ticket and three demo profiles.
2. Tap **Zur Warteliste**, call A12, complete it and use the undo arrow. Return to the overview to see updated counts.
3. Open **Patienten**. Search for Mira, clear the search, create a fictional alias and tap the new row to edit it. Deletion requires confirmation.
4. Restart the app. Profiles and ticket status persist. Undo history is intentionally session-only.
5. Rotate or unfold the device. At 720 logical pixels the bottom bar becomes a navigation rail.

Only enter invented aliases. The local SQLite file is unencrypted. Clearing application storage deletes all demo changes. There is no authentication, server sync, medical advice or AI service.

## Run on Android or iOS

Use stable Flutter with material_ui support and an Android emulator or iOS simulator (macOS and Xcode). Open **app/** in IntelliJ IDEA. Native runners are not checked in. Generate them once in a clean checkout, preserving existing Dart files.

```sh
cd app
flutter create --no-pub --platforms=android,ios --org dev.ermert --project-name mediflow .
flutter pub get
flutter analyze
flutter test
flutter run
```

The analysis and tests run without generating runners. GitHub Actions checks pull requests on Linux. A simulator or phone is still needed for native platform verification.

## Guide

- [App](app/) — Material UI, GoRouter, Riverpod and Drift
- [Architecture and review](docs/architecture.md) — persistence, state and acceptance checks
- [Contributor instructions](AGENTS.md) and [role descriptions](agents/)
- [Session records](session-logs/) — sanitized summaries, not complete transcripts

Next candidates are appointment planning and location switching. No distribution license has been granted.
