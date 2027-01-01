# MediFlow Mobile · Medic-Center Nürnberg

<!-- ALL-CONTRIBUTORS-BADGE:START - Do not remove or modify this section -->
[![All Contributors](https://img.shields.io/badge/all_contributors-3-orange.svg?style=flat-square)](#contributors-)
<!-- ALL-CONTRIBUTORS-BADGE:END -->

[Deutsch](#deutsch) · [English](#english) · [Dokumentation](docs/README.md)

## Deutsch

MediFlow ist meine Flutter-Arbeitsprobe für das Medic-Center Nürnberg. Die App verbindet Wartezimmer, Terminplanung und Schichtübergabe. Im Mittelpunkt steht eine Doppelbuchung bei unterbrochener Verbindung.

**In zwei Minuten ausprobieren**
Wähle auf der Anmeldeseite **Präsentation starten → Station wählen → Termin**. Der Termin um 09:00 Uhr ist bereits vergeben. Wähle 09:30 Uhr und prüfe die Bestätigung. Der Rundgang simuliert die Serverantworten und braucht weder Zugangsdaten noch Docker.

[Konflikt um 09:00 Uhr](docs/screenshots/booking-conflict.png) · [Bestätigung um 09:30 Uhr](docs/screenshots/booking-confirmed.png) · [Test mit zwei Geräten](backend/README.md#appointment-demo)

## Schnellstart · Quick start

Starte im Repository-Stamm mit installiertem Flutter-SDK und einem verbundenen Gerät oder Emulator. Behalte den Ordner `backend/` neben `app/`, damit die Tests das Handbuch finden.

```sh
cd app
flutter pub get
flutter run
```

Für die lokalen Prüfungen in `app/` nutze `flutter analyze` und `flutter test`. Die optionale [Server-Demo](backend/README.md) verwendet Serverpod und PostgreSQL.

## English

MediFlow is my Flutter work sample for Medic-Center Nürnberg. It brings the waiting room, appointments and shift handover together. The guided demo shows what happens when two reception desks book the same slot while one is offline.

Run the commands above from the repository root with a Flutter device or emulator connected. Select **Präsentation starten → Station wählen → Termin**. The simulated server rejects the 09:00 booking and confirms the 09:30 alternative. No account or Docker setup is required for the tour.

## Handbuch · User guide

| Thema / Topic | Deutsch | English |
| --- | --- | --- |
| Demo | [Rundgang](docs/manual.md#rundgang) | [Walkthrough](docs/manual.md#walkthrough) |
| Installation | [Einrichtung](docs/manual.md#installation) | [Getting started](docs/manual.md#getting-started) |
| UI | [Wireframes](docs/manual.md#wireframes-und-ui-mockups) | [Wireframes](docs/manual.md#wireframes-and-ui-mockups) |
| Architektur | [UML und Code](docs/manual.md#uml-und-code) | [UML and code](docs/manual.md#uml-and-code) |
| Tests | [Terminvergabe](docs/manual.md#qualitätssicherung-der-terminvergabe) | [Booking checks](docs/manual.md#booking-quality-checks) |
| Details | [Gesamtes Handbuch](docs/manual.md#deutsch) | [Full guide](docs/manual.md#english) |

**Nur synthetische Daten verwenden.** Die lokale SQLite-Datenbank ist unverschlüsselt. Diese Demo ist für keine echten Patientendaten vorgesehen.

**Use synthetic data only.** The local SQLite database is unencrypted. Do not enter real patient information.

## Contributors ✨

Jonas Ermert leitet das Projekt. OpenAI Codex und GitHub Copilot sind KI-Assistenten.

Jonas Ermert leads the project. OpenAI Codex and GitHub Copilot are AI coding assistants. [Legende · Contribution key](https://allcontributors.org/emoji-key/)

<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->
<table>
  <tbody>
    <tr>
      <td align="center" valign="top" width="33.33%"><a href="https://github.com/jonasermert"><img src="https://avatars.githubusercontent.com/u/1409808?v=4&size=72" width="72px" height="72px" alt="Jonas Ermert"/><br /><sub><b>Jonas Ermert</b></sub></a><br /><a href="#ideas-jonasermert" title="Ideas, Planning, & Feedback">🤔</a> <a href="#projectManagement-jonasermert" title="Project Management">📆</a> <a href="#maintenance-jonasermert" title="Maintenance">🚧</a></td>
      <td align="center" valign="top" width="33.33%"><a href="https://github.com/codex"><img src="https://avatars.githubusercontent.com/u/267193182?v=4&size=72" width="72px" height="72px" alt="OpenAI Codex"/><br /><sub><b>OpenAI Codex</b></sub></a><br /><a href="https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/commits?author=codex" title="Code">💻</a> <a href="https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/commits?author=codex" title="Tests">⚠️</a> <a href="https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/commits?author=codex" title="Documentation">📖</a></td>
      <td align="center" valign="top" width="33.33%"><a href="https://github.com/Copilot"><img src="https://avatars.githubusercontent.com/u/223556219?v=4&size=72" width="72px" height="72px" alt="GitHub Copilot"/><br /><sub><b>GitHub Copilot</b></sub></a><br /><a href="https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/commits?author=Copilot" title="Code">💻</a> <a href="https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/commits?author=Copilot" title="Tests">⚠️</a> <a href="https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/commits?author=Copilot" title="Documentation">📖</a></td>
    </tr>
  </tbody>
</table>

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->
