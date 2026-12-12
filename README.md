# MediFlow Mobile · Medic-Center Nürnberg

## Inhaltsverzeichnis

| [Deutsch](#deutsch) | [English](#english) |
|---|---|
| [Rundgang durch die App](#rundgang) | [App walkthrough](#walkthrough) |
| [Installation](#installation) | [Getting started](#getting-started) |
| [Tests und Messwerte](#tests-und-messwerte) | [Tests and benchmarks](#tests-and-benchmarks) |
| [Architektur und Planung](#architektur-und-planung) | [Architecture and roadmap](#architecture-and-roadmap) |
| [Agenten und Dokumentation](#agenten-und-dokumentation) | [Agents and documentation](#agents-and-documentation) |

## Deutsch

<img src="app/assets/mediflow.png" alt="MediFlow" width="80">

**MediFlow ist meine Flutter-Arbeitsprobe für die Bewerbung beim Medic-Center Nürnberg.** Sie zeigt, wie ein Praxisteam am Empfang zwischen Warteliste, Terminen und Aufgaben wechselt. Am Beispiel von zwei fiktiven Nürnberger Standorten lässt sich ausprobieren, wie die App Daten lokal trennt und sich an verschiedene Bildschirmgrößen anpasst.

Die Demo ist ein eigenständiges Bewerbungsprojekt. Sie bildet keine bestätigten internen Abläufe des Medic-Centers ab. **Bitte ausschließlich erfundene Daten verwenden.** Die SQLite-Dateien sind unverschlüsselt, die Rollenwahl simuliert Zugriffsrechte. Die App ist für den klinischen Einsatz ungeeignet.

### Rundgang

1. **Schicht beginnen.** Wähle **Nürnberg Mitte** und **Empfang** und tippe auf **Demo starten**. Beim ersten Start warten zwei Tickets, eines ist bereits aufgerufen. Die Kartei enthält drei Demoprofile.
2. **Ticket aufrufen.** Öffne **Zur Warteliste**, rufe A12 auf und schließe es ab. Der Pfeil **Rückgängig** stellt den vorherigen Status wieder her. Beim Neustart bleibt der Ticketstatus erhalten, die Rückgängig-Funktion beginnt von vorn.
3. **Profil finden.** Suche unter **Patienten** nach `Mira` oder `#1`. Bei gleichen Namen unterscheidet die Nummer die Profile. Öffne das Profil und verändere die Fensterbreite. Wenn genügend Platz vorhanden ist, stehen Liste und Profil nebeneinander. Auswahl und Suchtext bleiben erhalten.
4. **Direkt buchen.** Tippe im Profil auf **Termin planen**, wähle den Tag, einen fiktiven Titel und eine freie Uhrzeit. Nach dem Speichern erscheint die Buchung im Profil und im Kalender. Über **Termine** kannst du auch ohne Profil buchen. Pro Standort gibt es zwischen 08:00 und 18:00 Uhr jeweils einen Platz je halber Stunde.
5. **Erinnerung ausprobieren.** Öffne unter **Termine** eine Buchung, die mehr als 15 Minuten in der Zukunft liegt. Über die Glocke lässt sich eine lokale Erinnerung aktivieren. Sie enthält weder Namen noch Termintitel. Eine Stornierung entfernt die geplante Erinnerung.
6. **Aufgabe zuweisen.** Öffne **Aufgaben → Team**, lege ein fiktives Teammitglied an und weise ihm eine Aufgabe zu. Die Übersicht zeigt offene Aufgaben ohne Zuordnung, den Fortschritt im Team und die Termine der nächsten sieben Tage.
7. **Standort und Rolle prüfen.** Wechsle über das Standort-Symbol der Übersicht zu **Nürnberg Nord**. Die Änderungen aus Mitte bleiben dort getrennt. Melde dich ab und öffne die Demo als **Gast**, um die Leseansicht zu prüfen.

Über das Personensymbol mit Plus legst du ein Profil an. Im Profil findest du Bearbeiten und Löschen. Löschst du ein Profil oder ein Teammitglied, bleiben bestehende Termine beziehungsweise Aufgaben ohne Zuordnung erhalten. Das Löschen des lokalen App-Speichers entfernt die Demodaten.

### Installation

Der Benchmark verwendet Flutter 3.50.3. Für Android brauchst du das Flutter-SDK und einen Emulator oder ein Smartphone. Für den iOS-Simulator benötigst du macOS und Xcode. Die nativen Projektdateien sind enthalten. Für ein physisches iPhone richtest du die Signierung in Xcode ein.

Öffne in IntelliJ IDEA mit Flutter-Plugin den Ordner [app](app/) oder starte im Repository-Stamm mit folgenden Befehlen.

```sh
cd app
flutter pub get
flutter analyze
flutter test
flutter run
```

Die App funktioniert ohne Server und API-Schlüssel. Die [optionale Serverpod-Demo](backend/) stellt über Docker Compose und PostgreSQL fiktive Standortzahlen unter `GET /api/summary` bereit. Sie erhält keine lokalen App-Daten.

### Tests und Messwerte

| Frage | Ergebnis oder Prüfmöglichkeit |
|---|---|
| Wie lange dauerte die Umsetzung? | [1 h 11 min 39 s bis zum Merge von PR 7](benchmarks/HISTORY.md), einschließlich CI und Wartezeiten. Die aktive Arbeitszeit ist unbekannt. |
| Wie wurde die Teamfunktion bewertet? | [Eigene Aufgabe nach dem Vorbild von Flutter Bench](benchmarks/TASK.md). Vier Funktionsprüfungen und zwei Qualitätsprüfungen. Der [Vergleich in PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/8) zeigt die Auswirkungen einer Formatkorrektur. |
| Wie läuft die App mit 1.000 Profilen? | [MediFlow Bench](benchmarks/README.md) misst Datenbankoperationen und Scrollen getrennt. Der [Scrollvergleich](session-logs/2026-12-12-06.md#erster-scrollvergleich) zeigt die Werte vor und nach dem Umbau der Kartei. [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml) stellt Messdaten zum Download bereit. |

Der [Flutter-Workflow](.github/workflows/flutter.yml) prüft den Code, baut Android und iOS und führt den Empfangsablauf unter Linux aus. Mit einem verbundenen Gerät startest du im Ordner `app/` den Test über `flutter test integration_test/reception_test.dart`. Er verwendet eine eigene Datenbank im Arbeitsspeicher. Für Benachrichtigungen und Scrollverhalten steht der Vergleich mit echten Geräten aus.

### Architektur und Planung

Ab 720 logischen Pixeln Fensterbreite wechselt die Navigation an den linken Rand. Die Kartei entscheidet anhand ihres **verfügbaren Platzes**. Ab 640 logischen Pixeln neben der Navigation kann sie Liste und Profil gleichzeitig zeigen.

**Navigation**

```mermaid
flowchart TD
  Login["Standort und Rolle"] --> Home["Praxisübersicht"]
  Home --> Patients["Kartei"]
  Home --> Calendar["Termine"]
  Home --> Queue["Wartezimmer"]
  Home --> Tasks["Aufgaben"]
  Patients --> Profile["Profil und Verlauf"]
  Profile --> Slots["Termin buchen"]
  Profile --> Alias["Profil bearbeiten"]
  Calendar --> Slots
  Slots --> Reminders["Lokale Erinnerung"]
  Queue --> Call["Aufrufen und abschließen"]
  Tasks --> Filter["Offen und erledigt"]
  Tasks --> Team["Team und Zuweisung"]
  Home -.-> Assistant["Geplanter Assistent"]
  Assistant -.-> Docs["Dokumentensuche"]
```

**Datenfluss.** Die App schreibt über Drift in die lokale Datei des ausgewählten Standorts. Der separate Demo-Dienst liest aus seiner eigenen Datenbank. Gestrichelte Verbindungen zeigen geplante Erweiterungen.

```mermaid
flowchart TD
  UI["Flutter und Material UI"] --> Routes["GoRouter"]
  Routes --> State["Riverpod"]
  State --> Logic["Controller und Dienste"]
  Logic --> Local["Drift"]
  Local --> DB["SQLite pro Standort"]
  Logic -.-> Client["Geplanter Serverpod-Client"]
  Client -.-> Server["Serverpod-Demo"]
  Server --> PG["PostgreSQL"]
  Server -.-> Cache["Redis"]
  Server -.-> AI["KI-Dienst"]
```

<details>
<summary>Geplant · Offline-Synchronisierung</summary>

Bei späterer Synchronisierung soll eine standortübergreifende Buchung erst nach Bestätigung durch den Server verbindlich sein.

```mermaid
flowchart TD
  Edit["Änderung"] --> Store["Lokal speichern"]
  Store --> UI["Anzeige aktualisieren"]
  Store --> Queue["Ausstehende Änderungen"]
  Queue --> Online{"Server erreichbar?"}
  Online -->|Nein| Retry["Später versuchen"]
  Retry --> Queue
  Online -->|Ja| Send["Änderung mit Version senden"]
  Send --> Conflict{"Konflikt?"}
  Conflict -->|Ja| Review["Manuell klären"]
  Review --> Queue
  Conflict -->|Nein| Confirm["Bestätigen"]
```

</details>

<details>
<summary>Geplant · Praxisassistent mit Quellenangaben</summary>

```mermaid
flowchart TD
  Chat["Flutter-Chat"] --> API["Dart-Backend"]
  API --> Access{"Zugriff erlaubt?"}
  Access -->|Nein| Deny["Anfrage ablehnen"]
  Access -->|Ja| Search["Frage als Vektor abbilden"]
  Search --> Index["Freigegebene Dokumente durchsuchen"]
  Index --> Match{"Belege gefunden?"}
  Match -->|Nein| Stop["Fehlende Belege melden"]
  Match -->|Ja| Model["Antwort aus Belegen formulieren"]
  Model --> Cite["Quellen zur Prüfung anzeigen"]
```

</details>

### Agenten und Dokumentation

Die [Session-Logs](session-logs/) dokumentieren Aufträge, Entscheidungen und offene Prüfungen als bereinigte Zusammenfassungen. Ein Beispiel für parallele Arbeit ist [Sitzung 04](session-logs/2026-12-12-04.md) mit einem koordinierenden Agenten und fünf spezialisierten Agenten. Die ursprüngliche Planung beschreibt 25 mögliche Rollen. Die tatsächliche Besetzung steht im jeweiligen Protokoll.

<details>
<summary>Ursprünglicher Plan · 25 Rollen und gemeinsame Prüfung</summary>

```mermaid
flowchart TD
  Lead["Jonas · technische Leitung"] --> Coordinator["Koordination · 1"]
  Coordinator --> Design["Fachprozesse und Architektur · 4"]
  Coordinator --> Mobile["Flutter und Oberfläche · 6"]
  Coordinator --> Data["Daten und Dienste · 6"]
  Coordinator --> QA["Qualität und Sicherheit · 5"]
  Coordinator --> Ops["Auslieferung und Dokumentation · 3"]
  Design --> Review["Integration und Prüfung"]
  Mobile --> Review
  Data --> Review
  QA --> Review
  Ops --> Review
  Review --> Decision["Merge-Entscheidung durch Jonas"]
```

</details>

[Architekturdokumentation](docs/architecture.md) · [Arbeitsregeln](AGENTS.md) · [Rollen](agents/) · [Quellcode](app/lib/)

Für den Projektcode wurde keine Weiterverbreitungslizenz erteilt. Das App-Icon basiert auf [Lucide Heart Pulse](https://lucide.dev/icons/heart-pulse). Die [Icon-Lizenz](app/assets/LICENSE-lucide.txt) liegt bei.

[Zum Inhaltsverzeichnis](#inhaltsverzeichnis) · [English](#english)

---

## English

**MediFlow is my Flutter work sample for Medic-Center Nürnberg.** It follows a reception team as they call tickets, book appointments and assign tasks. Two fictional sites let reviewers check local data separation and see how the interface adapts to different screen sizes.

This independent application project does not describe verified internal procedures at Medic-Center. **Use fictional data only.** SQLite files are unencrypted, and the role selector simulates permissions. The app is unsuitable for clinical use. The walkthrough keeps the German labels shown in the app.

### Walkthrough

1. **Start a shift.** Choose **Nürnberg Mitte** and **Empfang** (reception), then tap **Demo starten**. A fresh database has two waiting tickets, one called ticket and three profiles.
2. **Call a ticket.** Open **Zur Warteliste**, call A12 and mark it complete. Use **Rückgängig** to undo the last change. Restarting keeps ticket status and resets undo history.
3. **Find a profile.** Open **Patienten** and search for `Mira` or `#1`. IDs distinguish people with identical names. Select the profile and resize the window. The list and profile appear side by side when space allows. The selection and search text survive resizing.
4. **Book directly.** Tap **Termin planen** in the profile. Choose a day, a fictional title and an available time. The saved booking appears in both the profile and the calendar. **Termine** also allows bookings without a linked profile. Each site has one slot per half hour between 08:00 and 18:00.
5. **Try reminders.** In **Termine**, find a booking more than 15 minutes away. Tap the bell to opt into a local reminder. The notification omits names and appointment titles. Cancelling a booking removes its scheduled reminder.
6. **Assign a task.** Open **Aufgaben → Team**, create a fictional team member and assign a task. The overview shows unassigned tasks, team progress and the next seven days of appointments.
7. **Check sites and roles.** Use the dashboard location icon to switch to **Nürnberg Nord**. Changes made in Mitte stay there. Sign out and choose **Gast** to check read-only access.

Use the person-plus icon to add a profile. Open a profile to edit or delete it. Removing a profile or team member leaves bookings or tasks unassigned. Clearing app storage removes all demo changes.

### Getting started

The benchmark uses Flutter 3.50.3. For Android, install the Flutter SDK and use an emulator or a phone. An iOS simulator requires macOS and Xcode. Android and iOS runners are included. Configure signing in Xcode for a physical iPhone.

Open [app](app/) in IntelliJ IDEA with the Flutter plugin or run these commands from the repository root.

```sh
cd app
flutter pub get
flutter analyze
flutter test
flutter run
```

The app runs without a server or API keys. The [optional Serverpod demo](backend/) uses Docker Compose and PostgreSQL to serve synthetic site totals through `GET /api/summary`. It receives no local app data.

### Tests and benchmarks

| Question | Evidence |
|---|---|
| How long did development take? | [1 h 11 min 39 s to the merge of PR 7](benchmarks/HISTORY.md), including CI and waiting. Active work time is unknown. |
| How was team assignment evaluated? | [Local task inspired by Flutter Bench](benchmarks/TASK.md), with four functional checks and two code quality checks. [PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/8) records the effect of formatting fixes. |
| How does the app handle 1,000 profiles? | [MediFlow Bench](benchmarks/README.md) times database operations and scrolling separately. The [scroll comparison](session-logs/2026-12-12-06.md#erster-scrollvergleich) covers both versions of the directory. Download the measurements from [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml). |

The [Flutter workflow](.github/workflows/flutter.yml) checks the code, builds Android and iOS and runs the reception flow on Linux. With a connected device, run `flutter test integration_test/reception_test.dart` from `app/`. It uses a separate in-memory database. Notification delivery and scrolling still need comparison on physical devices.

### Architecture and roadmap

At a window width of 720 logical pixels the navigation bar moves to the left. The directory uses the **remaining width**. It shows the list and profile side by side when at least 640 logical pixels are available.

**Mobile navigation**

```mermaid
flowchart TD
  Login["Site and role"] --> Home["Practice dashboard"]
  Home --> Patients["Directory"]
  Home --> Calendar["Appointments"]
  Home --> Queue["Waiting room"]
  Home --> Tasks["Tasks"]
  Patients --> Profile["Profile and history"]
  Profile --> Slots["Book an appointment"]
  Profile --> Alias["Edit profile"]
  Calendar --> Slots
  Slots --> Reminders["Local reminder"]
  Queue --> Call["Call and complete"]
  Tasks --> Filter["Open and completed"]
  Tasks --> Team["Team and assignments"]
  Home -.-> Assistant["Planned assistant"]
  Assistant -.-> Docs["Document search"]
```

**Data flow.** Drift writes to the selected site's local file. The standalone demo service reads its own database. Dashed paths show proposed extensions.

```mermaid
flowchart TD
  UI["Flutter and Material UI"] --> Routes["GoRouter"]
  Routes --> State["Riverpod"]
  State --> Logic["Controllers and services"]
  Logic --> Local["Drift"]
  Local --> DB["SQLite per site"]
  Logic -.-> Client["Planned Serverpod client"]
  Client -.-> Server["Serverpod demo"]
  Server --> PG["PostgreSQL"]
  Server -.-> Cache["Redis"]
  Server -.-> AI["AI service"]
```

<details>
<summary>Planned · Offline synchronization</summary>

Future cross-site bookings would require server confirmation before they become final.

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

</details>

<details>
<summary>Planned · Practice assistant with sources</summary>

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

</details>

### Agents and documentation

The [session logs](session-logs/) contain sanitized summaries of assignments, decisions and outstanding checks. [Session 04](session-logs/2026-12-12-04.md) illustrates parallel work with one coordinator and five specialist agents. The original plan describes 25 possible roles. Each session record identifies the actual participants.

<details>
<summary>Original plan · 25 roles and shared review</summary>

```mermaid
flowchart TD
  Lead["Jonas · technical lead"] --> Coordinator["Coordinator · 1"]
  Coordinator --> Design["Domain and architecture · 4"]
  Coordinator --> Mobile["Flutter and adaptive UI · 6"]
  Coordinator --> Data["Data and services · 6"]
  Coordinator --> QA["Quality and security · 5"]
  Coordinator --> Ops["Delivery and documentation · 3"]
  Design --> Review["Integration and review"]
  Mobile --> Review
  Data --> Review
  QA --> Review
  Ops --> Review
  Review --> Decision["Merge decision by Jonas"]
```

</details>

[Architecture notes](docs/architecture.md) · [Contributor instructions](AGENTS.md) · [Roles](agents/) · [Source code](app/lib/)

The project code has no distribution license. The icon is adapted from [Lucide Heart Pulse](https://lucide.dev/icons/heart-pulse). See the [icon license](app/assets/LICENSE-lucide.txt).

[Back to contents](#inhaltsverzeichnis) · [Deutsch](#deutsch)
