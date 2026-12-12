# MediFlow Mobile · Medic-Center Nürnberg

<img src="app/assets/mediflow.png" alt="MediFlow" width="92">

Private Flutter work sample for the Medic-Center Nürnberg application process. This independent prototype explores a fictional reception workflow. It is not affiliated with Medic-Center and is unsuitable for clinical use.

## Benchmarks

[Development timeline](benchmarks/HISTORY.md) · [Task and performance results](benchmarks/README.md) · [Run MediFlow Bench](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml)

The interval from the first GitHub commit to the merge of PR 7 was **1 h 11 min 39 s**, including waiting and CI. The project uses an independent rubric inspired by Flutter Bench. App timings and code evaluation are reported separately.

## Two-minute walkthrough

1. Choose **Nürnberg Mitte** and **Empfang**, tap **Demo starten**, then open **Praxisübersicht**. A new database starts with two waiting tickets, one called ticket and three demo profiles.
2. Tap **Zur Warteliste**, call A12, complete it and use the undo arrow. Return to the overview to see updated counts.
3. Open **Patienten**. Search for Mira, clear the search, create a fictional alias and tap the new row to view its appointments. Use the pencil to edit. Deletion requires confirmation.
4. Restart the app. Profiles and ticket status persist. Undo history is intentionally session-only.
5. Rotate or unfold the device. At 720 logical pixels the bottom bar becomes a navigation rail.
6. Use **Termine** to book a 30-minute slot between 08:00 and 18:00. Only one booking per slot and site is supported. Add and complete a task in **Aufgaben**.
7. On the dashboard use the location icon to switch to **Nürnberg Nord**. Each fictional site has its own database. Sign out and choose **Gast** to review read-only controls.
8. In **Aufgaben** open the team view. Create a fictional staff member and assign an open task. The dashboard shows progress and the number of unassigned tasks.
9. Link a future booking to a profile. Its details appear under **Patienten**. The seven-day chart begins today. For a booking more than 15 minutes away, use the bell to opt into a generic device notification. Cancel the appointment to remove the reminder.

## Optional local API

The [Serverpod demo](backend/) exposes synthetic site totals from PostgreSQL through a read-only route. It is independent of the Flutter databases. The planned Serverpod client in the diagram below is future work.


Only enter invented aliases. The local SQLite file is unencrypted. Clearing application storage deletes all demo changes. Role selection is a demo. There is no secure authentication, server sync, medical advice or AI service.

## Run on Android or iOS

Use stable Flutter with material_ui support and an Android emulator or iOS simulator (macOS and Xcode). Open **app/** in IntelliJ IDEA. Android and iOS runners are included. Use Xcode to configure signing for physical iOS devices.

```sh
cd app
flutter pub get
flutter analyze
flutter test
flutter run
```

GitHub Actions runs tests on Linux, builds Android debug and iOS simulator targets, and exercises the reception flow on a temporary Linux runner with a virtual display. Run `flutter test integration_test/reception_test.dart` with a connected device. The device test uses an in-memory database. Physical notification delivery still needs device verification.

## Guide

- [App](app/) — Material UI, GoRouter, Riverpod and Drift
- [Architecture and review](docs/architecture.md) — persistence, state and acceptance checks
- [Contributor instructions](AGENTS.md) and [role descriptions](agents/)
- [Session records](session-logs/) — sanitized summaries, not complete transcripts

The project code has no distribution license. The icon is adapted from [Lucide Heart Pulse](https://lucide.dev/icons/heart-pulse) with a teal background and mint pulse. See the [icon license](app/assets/LICENSE-lucide.txt).

## Planning diagrams

These sketches preserve the original product plan. The walkthrough above describes the shipped scope. Dashed paths mark proposed extensions.

### Mobile navigation

```mermaid
flowchart TD
  Login["Demo login · role & site"] --> Home["Practice dashboard"]
  Home --> Patients["Profiles"]
  Home --> Calendar["Appointments"]
  Home --> Queue["Waiting room"]
  Home --> Tasks["Tasks"]
  Patients --> Edit["Profile and history"]
  Edit --> Alias["Edit alias"]
  Calendar --> Slots["Day agenda & booking"]
  Queue --> Call["Call & complete"]
  Tasks --> Filter["Open and completed"]
  Tasks --> Team["Team and assignments"]
  Slots --> Reminders["Device reminders"]
  Home -.-> Assistant["Planned assistant"]
  Assistant -.-> Docs["Document search"]
```

### Application architecture

```mermaid
flowchart TD
  UI["Flutter · Material UI"] --> Routes["GoRouter shell"]
  Routes --> State["Riverpod state"]
  State --> Logic["Feature controllers & services"]
  Logic --> Local["Drift"]
  Local --> DB["SQLite on device"]
  Logic -.-> Client["Planned Serverpod client"]
  Client -.-> Server["Dart backend"]
  Server -.-> PG["PostgreSQL"]
  Server -.-> Cache["Redis"]
  Server -.-> AI["AI service"]
```

### Offline synchronization · future work

The current prototype writes locally. Proposed server-side bookings require confirmation before they become final.

```mermaid
flowchart TD
  Edit["Local edit"] --> Store["Save locally"]
  Store --> UI["Refresh screen"]
  Store --> Queue["Pending changes"]
  Queue --> Online{"Server reachable?"}
  Online -->|No| Retry["Retry later"]
  Retry --> Queue
  Online -->|Yes| Send["Submit versioned change"]
  Send --> Conflict{"Conflict?"}
  Conflict -->|Yes| Review["Human review"]
  Review --> Queue
  Conflict -->|No| Confirm["Mark synchronized"]
```

### Retrieval assistant · future work

```mermaid
flowchart TD
  Chat["Flutter chat"] --> API["Dart backend"]
  API --> Access{"Authorized?"}
  Access -->|No| Deny["Reject"]
  Access -->|Yes| Search["Embed question"]
  Search --> Index["Search permitted documents"]
  Index --> Match{"Evidence available?"}
  Match -->|No| Stop["Report missing evidence"]
  Match -->|Yes| Model["Generate grounded answer"]
  Model --> Cite["Show sources for review"]
```

### Coordination model · original 25-role plan

The figures are proposed responsibilities, not a count of active agents. See [session records](session-logs/) for actual participation.

```mermaid
flowchart TD
  Lead["Jonas · technical lead"] --> Coordinator["Coordinator · 1"]
  Coordinator --> Design["Domain & architecture · 4"]
  Coordinator --> Mobile["Flutter & adaptive UI · 6"]
  Coordinator --> Data["Data & services · 6"]
  Coordinator --> QA["Quality & security · 5"]
  Coordinator --> Ops["Delivery & documentation · 3"]
  Design --> Integration["Integration & review"]
  Mobile --> Integration
  Data --> Integration
  QA --> Integration
  Ops --> Integration
  Integration --> Decision["Human merge decision"]
```
