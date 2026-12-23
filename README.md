# MediFlow Mobile · Medic-Center Nürnberg

<!-- ALL-CONTRIBUTORS-BADGE:START - Do not remove or modify this section -->
[![All Contributors](https://img.shields.io/badge/all_contributors-3-orange.svg?style=flat-square)](#contributors-)
<!-- ALL-CONTRIBUTORS-BADGE:END -->

## Inhaltsverzeichnis

**[Deutsch](#deutsch)** · [T3 Code](#t3-code) · [Qualitätssicherung der Terminvergabe](#qualitätssicherung-der-terminvergabe) · [Projektstruktur](#projektstruktur) · [Git-Tree](#branch-verlauf-des-projekts) · [Demo in zwei Minuten](#präsentationsmodus) · [Testfälle](#testfälle-und-ergebnisse) · [Session-Logs](session-logs/) · [Abschlussprüfung](session-logs/2026-12-13-43.md)

**[English](#english)** · [Booking quality checks](#booking-quality-checks) · [Project structure](#project-structure) · [Git tree](#project-branch-history) · [Two-minute demo](#presentation-mode) · [Test cases](#test-cases-and-results) · [Session logs](session-logs/) · [Final review in German](session-logs/2026-12-13-43.md)

<details open>
<summary><strong>Deutsch · Kapitelübersicht</strong></summary>

1. **App kennenlernen**
   - [Tech-Stack-Übersicht](#tech-stack-übersicht)
   - [FAQ (Deutsch)](#faq-deutsch)
   - [Präsentationsmodus](#präsentationsmodus)
   - [Rundgang durch die App](#rundgang)

2. **Oberfläche und Navigation**
   - [Wireframes und UI-Mockups](#wireframes-und-ui-mockups)
   - [Navigationsfluss (Screenflow)](#navigationsfluss-screenflow)

3. **Einrichtung und Zugang**
   - [Installation](#installation)
   - [Docker und Docker Compose](#docker-und-docker-compose)
   - [Häufige Probleme beim Start](#häufige-probleme-beim-start)
   - [Anmeldung und Rollen](#anmeldung-und-rollen)

4. **Abläufe in der Praxis**
   - [Praxisassistent mit Quellen](#praxisassistent-mit-quellen)
   - [Wartezimmer abgleichen](#wartezimmer-abgleichen)
   - [Digitale Schichtübergabe](#digitale-schichtübergabe)
   - [Termine reservieren](#termine-reservieren)
   - [Praxiszeit und Testmatrix](#praxiszeit-und-testmatrix)

5. **Technische Umsetzung**
   - [Projektstruktur](#projektstruktur)
   - [API-Schnittstellen und Endpunkte](#api-schnittstellen-und-endpunkte)
   - [Datenbanken](#datenbanken)
   - [Wichtige Codefragmente](#wichtige-codefragmente)
   - [Jonas Theme einbinden](#jonas-theme-einbinden)
   - [UML und Code](#uml-und-code)

6. **Qualität und Projektverlauf**
   - [Git-Tree – Branch-Verlauf des Projekts](#branch-verlauf-des-projekts)
   - [Projektverlauf im Gantt-Diagramm](#projektverlauf-im-gantt-diagramm)
   - [Testfälle und Ergebnisse](#testfälle-und-ergebnisse)
     - [Unit-Tests](#unit-tests)
     - [UI-Tests mit Flutter](#ui-tests-mit-flutter)
     - [Manuelle Tests](#manuelle-tests)
     - [Tests lokal wiederholen](#tests-lokal-wiederholen)
   - [Tests und Messwerte](#tests-und-messwerte)
   - [Architektur und Planung](#architektur-und-planung)
   - [Agenten und Dokumentation](#agenten-und-dokumentation)

</details>

<details>
<summary><strong>English · Contents</strong></summary>

1. **Explore the app**
   - [Tech stack overview](#tech-stack-overview)
   - [FAQ (English)](#faq-english)
   - [Presentation mode](#presentation-mode)
   - [App walkthrough](#walkthrough)

2. **Interface and navigation**
   - [Wireframes and UI mockups](#wireframes-and-ui-mockups)
   - [Screen flow](#screen-flow)

3. **Setup and access**
   - [Getting started](#getting-started)
   - [Docker and Docker Compose](#docker-and-docker-compose)
   - [Troubleshooting startup issues](#troubleshooting-startup-issues)
   - [Sign-in and roles](#sign-in-and-roles)

4. **Practice workflows**
   - [Practice assistant with sources](#practice-assistant-with-sources)
   - [Queue synchronization](#queue-synchronization)
   - [Shift handover](#shift-handover)
   - [Appointment reservations](#appointment-reservations)
   - [Practice time and test matrix](#practice-time-and-test-matrix)

5. **Implementation**
   - [Project structure](#project-structure)
   - [API endpoints](#api-endpoints)
   - [Databases](#databases)
   - [Key code excerpts](#key-code-excerpts)
   - [Integrating Jonas Theme](#integrating-jonas-theme)
   - [UML and code](#uml-and-code)

6. **Quality and project history**
   - [Git tree – Project branch history](#project-branch-history)
   - [Project timeline in a Gantt chart](#project-timeline-in-a-gantt-chart)
   - [Test cases and results](#test-cases-and-results)
     - [Unit tests](#unit-tests-in-dart)
     - [Flutter UI tests](#flutter-ui-tests)
     - [Manual tests](#manual-tests)
     - [Run the tests locally](#run-the-tests-locally)
   - [Tests and benchmarks](#tests-and-benchmarks)
   - [Architecture and roadmap](#architecture-and-roadmap)
   - [Agents and documentation](#agents-and-documentation)

</details>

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

## Deutsch

<img src="app/assets/mediflow.png" alt="MediFlow" width="80">

**MediFlow ist meine Flutter-Arbeitsprobe für die Bewerbung beim Medic-Center Nürnberg.** Zwei Empfangsplätze wollen denselben Termin buchen. Während einer davon offline ist, vergibt der andere den letzten freien Platz. MediFlow hält beide Anfragen fest, zeigt den Konflikt nach dem Abgleich und bietet eine Ersatzzeit an. Dabei bleiben Titel und Profil auf dem jeweiligen Gerät.

**Zum Einstieg** öffne die [lokale Flutter-App](#installation) und wähle **Präsentation starten → Station wählen → Termin**. Der Rundgang simuliert die Serverantworten. Ohne Installation zeigen zwei Aufnahmen den [Konflikt um 09:00 Uhr](docs/screenshots/booking-conflict.png) und die [Bestätigung für 09:30 Uhr](docs/screenshots/booking-confirmed.png).

Für den Test mit zwei Geräten gibt es eine [Anleitung zur Doppelbuchung](backend/README.md#appointment-demo). Die [Server-Demo](#anmeldung-und-rollen) ergänzt Anmeldung, Standortrechte und den Abgleich über Serverpod und PostgreSQL. Der [Praxisassistent](#praxisassistent-mit-quellen) beantwortet Fragen aus dem fiktiven Handbuch des gewählten Standorts. Die [Codebeispiele](#wichtige-codefragmente) zeigen, wie Flutter, Riverpod und Drift zusammenspielen.

Die Demo ist ein eigenständiges Bewerbungsprojekt. Sie bildet keine bestätigten internen Abläufe des Medic-Centers ab. **Bitte ausschließlich erfundene Daten verwenden.** Die SQLite-Dateien sind unverschlüsselt. In der lokalen Demo wird die Rolle frei gewählt. Die App ist für den klinischen Einsatz ungeeignet.

### Tech-Stack-Übersicht

**Was passiert, wenn der Empfang offline einen Termin vormerkt?** Flutter zeigt die Vormerkung, Riverpod aktualisiert die Ansicht und Drift speichert die Anfrage in SQLite. Sobald die Server-Demo wieder verbunden ist, sendet sie die Anfrage an Serverpod. In PostgreSQL kann für denselben Standort und dasselbe Zeitfenster nur eine Anfrage den Status `confirmed` erhalten. Der [Buchungsablauf](#ein-termin-mit-zwei-anfrage-ids) zeigt, wie die App auf einen Konflikt reagiert.

![MediFlow-Wortwolke mit Flutter und Dart im Zentrum, Riverpod, Drift, SQLite, Serverpod, PostgreSQL, Docker Compose und den weiteren Projektwerkzeugen.](docs/tech-stack.svg)

Blau kennzeichnet die mobile App, Türkis die Datenhaltung und Dienste, Orange die Werkzeuge für Build, Tests und Dokumentation. Die Schriftgröße hebt die zentralen Technologien hervor. Sie gibt keine gemessenen Codeanteile an.

| Bereich | Technologien | Beispiel im Projekt |
|---|---|---|
| Oberfläche | Flutter, Dart, Material 3, Jonas Theme | [Die App](app/lib/main.dart) übernimmt Farben und Typografie für den hellen und dunklen Modus. |
| Zustand und Navigation | Riverpod, go_router | [Provider](app/lib/data/workspace.dart) liefern die Daten des gewählten Standorts. Der [Router](app/lib/app/shell.dart) verbindet die fünf Hauptbereiche. |
| Lokaler Speicher und Zeit | Drift, SQLite, timezone, clock | [Practice](app/lib/data/practice.dart) verwaltet die Standortdateien. [PracticeTime](app/lib/domain/booking_schedule.dart) berechnet Termine in Berliner Zeit. |
| Native Funktionen | Kotlin auf Android, Swift auf iOS | Ein [Flutter-Kanal](app/lib/features/reminders.dart) übergibt Erinnerungen an [Android](app/android/app/src/main/kotlin/dev/ermert/mediflow/MainActivity.kt) und [iOS](app/ios/Runner/AppDelegate.swift). |
| Server und Datenbank | Serverpod, PostgreSQL | Die [Reservierungsroute](backend/bin/reservations_route.dart) und ein [eindeutiger Index](backend/db/002-reservations.sql) sichern konkurrierende Buchungen ab. |
| Praxisassistent | Dart, optional Ollama mit Qwen2.5 | Die [Handbuchsuche](backend/bin/handbook.dart) liefert Quellen auch ohne Modell. Der [Ollama-Client](backend/bin/ollama.dart) erhält nur die Frage und passende Belege. |
| Build und Betrieb | Gradle, Docker Compose | [Gradle](app/android/app/build.gradle.kts) baut die Android-App. [Compose](#docker-und-docker-compose) startet die lokalen Serverdienste. |
| Qualität und Dokumentation | flutter_test, integration_test, GitHub Actions, Mermaid | [Widgettests](app/test/), [Integrationstests](app/integration_test/), [Workflows](.github/workflows/) und [Diagramme](docs/uml/) dokumentieren und prüfen die Abläufe. |

Die Abhängigkeiten findest du in den Paketdateien der [App](app/pubspec.yaml) und des [Backends](backend/pubspec.yaml). Die aufgelösten Versionen stehen in den [Flutter-](app/pubspec.lock) und [Server-Lockfiles](backend/pubspec.lock).

### FAQ (Deutsch)

<details>
<summary><strong>Wie kann ich MediFlow in zwei Minuten ausprobieren?</strong></summary>

Wähle **Präsentation starten → Station wählen → Termin**. Merke 09:00 Uhr vor und frage anschließend 09:30 Uhr an. So siehst du einen Buchungskonflikt und seine Lösung ohne Konto oder Server. Der [Rundgang](#präsentationsmodus) verwendet eigene Daten im Arbeitsspeicher. Für die Live-Demo mit App und Backend gibt es einen [Ablauf fürs Bewerbungsgespräch](docs/bewerbungsgespraech.md).

</details>

<details>
<summary><strong>Darf ich echte Patientendaten eingeben?</strong></summary>

Nein. Verwende ausschließlich erfundene Angaben, auch in Aufgaben, Fragen und Übergaben. Die lokalen SQLite-Dateien sind unverschlüsselt. MediFlow ist eine Arbeitsprobe für fiktive Praxisabläufe.

</details>

<details>
<summary><strong>Was passiert, wenn zwei Empfangsplätze denselben Termin buchen?</strong></summary>

In der Server-Demo kann nur eine Anfrage den Platz erhalten. **Vorgemerkt** bedeutet, dass die Bestätigung noch aussteht. Zeigt die App **Zeit bereits belegt**, behält **Neue Zeit wählen** das Profil und den Titel bei. Das [Sequenzdiagramm](#ein-termin-mit-zwei-anfrage-ids) zeigt, warum der zweite Versuch eine eigene Anfrage-ID erhält.

</details>

<details>
<summary><strong>Warum sehe ich einen bestätigten Termin ohne Namen oder gar nicht?</strong></summary>

Öffne **Termine** in der Server-Demo und prüfe Standort und Datum in Nürnberger Zeit (`Europe/Berlin`). Auf dem Gerät, das gebucht hat, zeigt der Kalender den lokalen Termin mit Profil und Titel. Ein anderes Gerät sieht nach **Freie Zeiten aktualisieren** nur, dass das Zeitfenster belegt ist. Profile und Titel bleiben lokal. Die Offline-Demo verwendet eigene Daten und zeigt keine Serverbuchungen.

</details>

<details>
<summary><strong>Warum sehe ich meinen Check-in auf dem zweiten Gerät nicht?</strong></summary>

Prüfe, ob beide Geräte in der [Server-Demo](#anmeldung-und-rollen) am selben Standort angemeldet sind. Öffne auf beiden die Übersicht oder das Wartezimmer. Nach jedem Abgleich wartet die App acht Sekunden. Vergleiche die Aufrufnummer, denn die Zuordnung zum Profil bleibt auf dem ersten Gerät.

</details>

<details>
<summary><strong>Was kann ich bei einem Netzausfall noch erledigen?</strong></summary>

In der lokalen Demo kannst du ohne Server arbeiten. In der Server-Demo kannst du bis zum Ablauf der Sitzung Änderungen lokal erfassen. Offene Terminwünsche und Absagen überstehen auch einen Neustart. Melde dich anschließend mit Zugriff auf den betreffenden Standort an und prüfe den [Abgleich](#wartezimmer-abgleichen).

</details>

<details>
<summary><strong>Wie sieht die nächste Schicht meine Notiz?</strong></summary>

Öffne am selben Gerät und Standort **Übersicht → Schichtübergabe → Verlauf**. Klappe den Eintrag auf und bestätige die Übernahme. Die [Übergabe](#digitale-schichtübergabe) hält den Stand beim Speichern fest. Offene Aufgaben bleiben offen.

</details>

<details>
<summary><strong>Braucht der Praxisassistent ein Sprachmodell?</strong></summary>

Nein. Mit einem Praxiskonto kannst du das [freigegebene Handbuch durchsuchen](#praxisassistent-mit-quellen). Das optionale lokale Modell wählt belegte Sätze aus. Findet die Suche für deine Rolle und deinen Standort keinen passenden Abschnitt, zeigt die App das an und überspringt den Modellaufruf.

</details>

<details>
<summary><strong>Wie kann ich die Arbeit mit KI-Agenten nachvollziehen?</strong></summary>

Die [Session-Logs](session-logs/) halten Aufgaben, Entscheidungen, Tests und offene Punkte fest. [Sitzung 33](session-logs/2026-12-12-33.md) beschreibt beispielsweise, wie zwei Empfangsplätze einen Konflikt erzeugt und aufgelöst haben. Unter [Agenten und Dokumentation](#agenten-und-dokumentation) findest du die ursprüngliche Rollenplanung.

</details>

### Präsentationsmodus

Wähle auf dem Anmeldebildschirm **Präsentation starten**. Der Rundgang funktioniert auch ohne Konto, Server oder Sprachmodell. Über **Station wählen** kannst du direkt zu einer der fünf Stationen springen. Für einen kurzen Einstieg empfehle ich **Termin** und das dazugehörige [UML-Sequenzdiagramm](#ein-termin-mit-zwei-anfrage-ids).

| Station | Zum Ausprobieren | Was passiert dabei? |
|---|---|---|
| Warteliste | A12 aufrufen und den Aufruf zurücknehmen | Die Zahl der Wartenden wechselt von zwei auf eins und wieder zurück. |
| Termin | **09:00 vormerken**, dann **09:30 anfragen** | Die simulierte Gegenstelle meldet den ersten Platz als belegt. Der Ersatztermin bleibt mit Profil #1 verknüpft. |
| Team | „Tagesplan prüfen“ an Nora Demo übergeben und abschließen | Beim Zurückblättern sind Zuständigkeit und Status noch sichtbar. |
| Handbuch | Die Quelle in Mitte aufklappen und zu Nord wechseln | Zwei vorbereitete [Handbuchauszüge](backend/knowledge/handbook.json) zeigen unterschiedliche Abholzeiten. Hier läuft keine KI-Anfrage. |
| Messwerte | Die Entwicklungsschritte und Datenbankzeiten aufklappen | Die Ansicht zeigt die [Zeit bis PR 7](benchmarks/HISTORY.md), den [Scrollvergleich](session-logs/2026-12-12-06.md#erster-scrollvergleich) und [Messungen aus PR 13](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/runs/48969632385/job/150617245209). |

**Rundgang zurücksetzen** beginnt nach Bestätigung mit frischen Beispieldaten. **Beenden** oder das Schließen der Präsentation führt zur Anmeldung. Die ersten drei Stationen nutzen die reguläre App-Logik mit eigenen Datenbanken im Arbeitsspeicher. Gespeicherte Daten der [freien Demo](#rundgang) bleiben erhalten.

### Rundgang

Starte die App für diesen Rundgang ohne Serveroption. Mit den fiktiven Beispieldaten kannst du eine Schicht am Empfang durchspielen.

1. **Schicht beginnen.** Wähle **Nürnberg Mitte** und **Empfang** und tippe auf **Demo starten**. Beim ersten Start warten zwei Tickets, eines ist bereits aufgerufen. Die Kartei enthält drei Demoprofile.
2. **Ticket aufrufen.** Öffne **Zur Warteliste**, rufe A12 auf und schließe es ab. Der Pfeil **Rückgängig** stellt den vorherigen Status wieder her. Beim Neustart bleibt der Ticketstatus erhalten, die Rückgängig-Funktion beginnt von vorn.
3. **Profil finden.** Suche unter **Patienten** nach `Mira` oder `#1`. Bei gleichen Namen unterscheidet die Nummer die Profile. Öffne das Profil und verändere die Fensterbreite. Wenn genügend Platz vorhanden ist, stehen Liste und Profil nebeneinander. Auswahl und Suchtext bleiben erhalten.
4. **Direkt buchen.** Tippe im Profil auf **Termin planen**, wähle den Tag, einen fiktiven Titel und eine freie Uhrzeit. Nach dem Speichern erscheint die Buchung im Profil und im Kalender. Über **Termine** kannst du auch ohne Profil buchen. Pro Standort gibt es zwischen 08:00 und 18:00 Uhr jeweils einen Platz je halber Stunde.
5. **Erinnerung ausprobieren.** Öffne unter **Termine** eine Buchung, die mehr als 15 Minuten in der Zukunft liegt. Über die Glocke lässt sich eine lokale Erinnerung aktivieren. Sie enthält weder Namen noch Termintitel. Android stellt zukünftige Erinnerungen nach einem Geräte-Neustart wieder her; abgelaufene werden verworfen. Glockensymbol und Menü zeigen blockierte Berechtigungen sowie bekannte Planungs- oder Zustellprobleme an und aktualisieren sich beim Zurückkehren in die App. Android-Alarme können sich verzögern; eine tatsächliche Anzeige lässt sich nicht zuverlässig bestätigen. Eine Stornierung entfernt die geplante Erinnerung.
6. **Aufgabe zuweisen.** Öffne **Aufgaben → Team**, lege ein fiktives Teammitglied an und weise ihm eine Aufgabe zu. Die Übersicht zeigt offene Aufgaben ohne Zuordnung, den Fortschritt im Team und die Termine der nächsten sieben Tage.
7. **Standort und Rolle prüfen.** Wechsle über das Standort-Symbol der Übersicht zu **Nürnberg Nord**. Die Änderungen aus Mitte bleiben dort getrennt. Melde dich ab und öffne die Demo als **Gast**, um die Leseansicht zu prüfen.

Über das Personensymbol mit Plus legst du ein Profil an. Im Profil findest du Bearbeiten und Löschen. Löschst du ein Profil oder ein Teammitglied, bleiben bestehende Termine beziehungsweise Aufgaben ohne Zuordnung erhalten. Das Löschen des App-Speichers entfernt die lokalen Demodaten und alle noch nicht übertragenen Änderungen.

In der lokalen Demo kannst du im Buchungsdialog **wöchentliche Serien mit 2 bis 12 Terminen** anlegen; die Anzahl schließt den ersten Termin ein. Im Kalender lassen sich einzelne Termine oder eine Serie bearbeiten und absagen: nur die ausgewählte Wiederholung, diese und die folgenden oder alle zukünftigen Wiederholungen. Bei Änderungen dient der ausgewählte Termin als Wochenanker; vergangene Termine bleiben unverändert. Eine einzelne Wiederholung kann als Ausnahme auf einen anderen Tag verschoben werden. Konflikte verhindern die ganze Änderung, nicht nur einzelne Buchungen. Serverreservierungen bleiben Einzeltermine und unverändert.

Über das Symbol **Termin-Warteliste** im lokalen Kalender kannst du eine fiktive Anfrage mit Profil, Datumsbereich, Zeitfenster, Dauer und optionalem Mitarbeitendenwunsch vormerken. Wird ein passender lokaler Termin abgesagt, erhält jeweils die älteste passende Anfrage ein Angebot; der freigewordene Platz bleibt bis zur Antwort reserviert. Erst **Annehmen** erstellt den lokalen Termin. Bei **Ablehnen** oder spätestens nach 24 Stunden beziehungsweise zum Terminbeginn geht das Angebot an die nächste passende Person. Die Warteliste und Angebote bleiben auf diesem Gerät; es gibt keine Server-, SMS- oder E-Mail-Benachrichtigungen. Das Löschen eines Demoprofils entfernt auch seine aktiven Anfragen.

Für lokale Termine lässt sich zusätzlich der Ablaufstatus **Geplant**, **Angekommen**, **In Bearbeitung** oder **Abgeschlossen** setzen. Der Status ist unabhängig von **Nur lokal** oder **Bestätigt**. Der Kalender und die Terminhistorie im Profil zeigen den aktuellen Stand; der Statusverlauf hält frühere Änderungen mit Zeitpunkt und aktiver Demo-Rolle fest. Korrekturen sind möglich und werden als weitere Änderung protokolliert. Im Servermodus bleibt der Ablaufstatus unverändert; die lokale Demo-Rolle identifiziert keine einzelne Person.

### Wireframes und UI-Mockups

Die neun Mockups zeigen die Flutter-Widgets der lokalen Demo bei 450 × 910 logischen Pixeln. Für diese Vorschau hebt ein blaues Farbschema die Bedienelemente hervor. Das Theme der App bleibt unverändert. Ein Klick öffnet die jeweilige Ansicht in voller Größe.

**1 · Vom Start ins Wartezimmer**

<p align="center">
  <a href="docs/wireframes/start.webp"><img src="docs/wireframes/start.webp" width="31%" alt="Start mit Standortwahl, Empfang und Demo starten"></a>
  <a href="docs/wireframes/dashboard.webp"><img src="docs/wireframes/dashboard.webp" width="31%" alt="Praxisübersicht mit zwei Wartenden und Zur Warteliste"></a>
  <a href="docs/wireframes/queue.webp"><img src="docs/wireframes/queue.webp" width="31%" alt="Wartezimmer mit Check-in und drei Beispieltickets"></a>
</p>

Wähle **Empfang** und tippe auf **Demo starten**. In der Praxisübersicht führt **Zur Warteliste** ins Wartezimmer. Die drei Beispieltickets sind schon vor dem ersten Check-in vorhanden.

**2 · Von der Ankunft zur Schichtübergabe**

<p align="center">
  <a href="docs/wireframes/check-in.webp"><img src="docs/wireframes/check-in.webp" width="31%" alt="Ankunft erfassen mit Mira Demo, Ohne Termin und Wartebereich 1"></a>
  <a href="docs/wireframes/visit.webp"><img src="docs/wireframes/visit.webp" width="31%" alt="Neuer Besuch mit Aufrufnummer und Aktion Aufrufen"></a>
  <a href="docs/wireframes/handover.webp"><img src="docs/wireframes/handover.webp" width="31%" alt="Schichtübergabe mit offenen Aufgaben, Besuchen und Notizfeld"></a>
</p>

Öffne **Check-in**, wähle **Mira Demo**, **Ohne Termin** und einen Wartebereich. Nach **Einchecken** zeigt die Besuchskarte eine Aufrufnummer. Kehre zur **Übersicht** zurück und öffne **Schichtübergabe**. Dort findest du dieselbe Nummer unter den laufenden Besuchen.

**3 · Profil, Kalender und Aufgaben**

<p align="center">
  <a href="docs/wireframes/profile.webp"><img src="docs/wireframes/profile.webp" width="31%" alt="Demoprofil mit Termin planen"></a>
  <a href="docs/wireframes/calendar.webp"><img src="docs/wireframes/calendar.webp" width="31%" alt="Teamkalender mit Standortwahl und Termin anlegen"></a>
  <a href="docs/wireframes/tasks.webp"><img src="docs/wireframes/tasks.webp" width="31%" alt="Aufgabenliste mit Team, Filtern und neuer Aufgabe"></a>
</p>

Die letzte Reihe zeigt drei getrennte Ziele. **Termin planen** im Profil übernimmt die Person in die Buchung. Im Kalender funktioniert **Termin anlegen** auch ohne Profil. Unter **Aufgaben** weist du über das Personensymbol eine Aufgabe zu.

### Navigationsfluss (Screenflow)

**Welche Ansicht öffnet sich zuerst?** Beide Startbildschirme bieten die [Präsentation](#präsentationsmodus) an. Beim Beenden kehrst du zur Anmeldung zurück. Ein lokaler Gast kann die Praxisbereiche lesend erkunden. Ein Servergast sieht ausschließlich anonyme Ticketzahlen. [MediFlow](app/lib/main.dart) wählt die passende Ansicht, bevor es den Router der Praxis öffnet.

![Start mit Präsentation, lokaler Rollenwahl oder Serveranmeldung. Bei ungültigen Zugangsdaten ist ein neuer Versuch möglich.](docs/uml/navigation-de.svg)

[Mermaid-Quelle](docs/uml/navigation-de.mmd) · [Sitzung und Rechte](app/lib/data/session.dart)

**Wie wechsle ich den Bildschirm?** Der [Flutter-Router](app/lib/app/shell.dart) bietet im Praxisbereich fünf Hauptziele. Ab 720 logischen Pixeln Fensterbreite wandert die Navigationsleiste vom unteren an den linken Rand. Die folgenden Pfade sind interne Flutter-Routen. Die [HTTP-Endpunkte](#api-schnittstellen-und-endpunkte) stehen im eigenen Kapitel.

- **Übersicht** `/` öffnet die [Praxisübersicht](app/lib/features/dashboard.dart). Wer bearbeiten darf, erreicht hier Synchronisierung `/sync` und Schichtübergabe `/handover`. In der Server-Demo kommt für das Team der Assistent `/assistant` hinzu. Nur die angemeldete Praxisleitung sieht die Kontoverwaltung `/accounts`. Zurück führt jeweils zur Übersicht.
- **Patienten** `/patients` öffnet die [Kartei](app/lib/features/patients/screen.dart). Wähle ein Profil, um einen Termin zu planen. Bei ausreichender Breite bleibt die Liste neben dem Profil sichtbar.
- **Wartezimmer** `/queue` öffnet das [Wartezimmer](app/lib/features/waiting_room/screen.dart). Der [Check-in-Dialog](app/lib/features/waiting_room/check_in.dart) legt sich über diese Ansicht.
- **Termine** `/appointments` öffnet den [Kalender](app/lib/features/appointments.dart). Wähle einen Tag, um Termine anzusehen oder eine Buchung zu beginnen.
- **Aufgaben** `/tasks` öffnet die [Aufgabenliste](app/lib/features/tasks.dart). Über **Team** gelangst du zu den Mitarbeitenden, über die Aufgabe zur Zuweisung.

**Was passiert nach dem Check-in?** Abbrechen führt ohne neuen Besuch ins Wartezimmer zurück. Schlägt das Speichern fehl, bleibt der Dialog für Korrekturen offen. Nach erfolgreichem Speichern erscheint der Besuch im Wartezimmer. Über die Übersicht erreichst du die [Schichtübergabe](#digitale-schichtübergabe).

![Check-in ab der Übersicht mit Abbruch, Speicherfehler, erfolgreicher Rückkehr ins Wartezimmer und separater Schichtübergabe.](docs/uml/check-in-de.svg)

[Mermaid-Quelle](docs/uml/check-in-de.mmd) · [Zurück zum Inhaltsverzeichnis](#inhaltsverzeichnis)

### Installation

Der Benchmark verwendet Flutter 3.50.3. Die Oberfläche nutzt Jonas Theme im hellen oder dunklen Systemmodus. Für Android brauchst du das Flutter-SDK und einen Emulator oder ein Smartphone. Für den iOS-Simulator benötigst du macOS und Xcode. Die nativen Projektdateien sind enthalten. Für ein physisches iPhone richtest du die Signierung in Xcode ein.

Klone das gesamte Repository. Git lädt beim ersten Paketabruf auch [Jonas Theme](#jonas-theme-einbinden). Öffne in IntelliJ IDEA mit Flutter-Plugin den Ordner [app](app/) und starte [lib/main.dart](app/lib/main.dart). Lass den Ordner [backend](backend/) neben `app/` liegen, denn die Präsentationstests vergleichen ihre Beispiele mit dem Handbuch. Docker ist dafür nicht erforderlich.

Alternativ im Repository-Stamm ausführen.

```sh
cd app
flutter pub get
flutter analyze
flutter test
flutter run
```

Die App startet standardmäßig ohne Netzwerkzugriff auf den Demo-Server. Du brauchst keinen API-Schlüssel.

### Docker und Docker Compose

**Wann brauche ich Docker?** Die [lokale Demo](#installation) und die [Präsentation](#präsentationsmodus) laufen direkt in Flutter. Für die Server-Demo startet Docker Compose auf dem Entwicklungsrechner die Dienste, die mehrere Geräte gemeinsam nutzen. Die App läuft weiterhin auf dem Smartphone oder im Simulator.

![Die Flutter-App erreicht Serverpod über Port 8082. PostgreSQL und optional Ollama nutzen getrennte Volumes im Compose-Projekt.](docs/uml/docker-de.svg)

[Mermaid-Quelle](docs/uml/docker-de.mmd) · [Compose-Konfiguration](backend/compose.yaml) · [Dockerfile](backend/Dockerfile)

- **`server`** stellt die [HTTP-Endpunkte](#api-schnittstellen-und-endpunkte) unter `http://127.0.0.1:8082/api` bereit. Beim Image-Build prüft eine erste Stufe den Freigabestand des Handbuchs. Die zweite übernimmt die geprüfte Fassung, prüft die Dart-Abhängigkeiten gegen das Lockfile und führt die statische Analyse aus. Der Dienst läuft als `nobody`.
- **`db`** speichert unter anderem Konten, Sitzungen, Besuche und Reservierungen in PostgreSQL 17. Compose wartet auf den Datenbank-Healthcheck. Die Daten bleiben im Volume `queue-data` erhalten.
- **`ollama`** läuft optional im Profil `ai`. Das [Setup mit lokaler KI](#praxisassistent-mit-quellen) lädt `qwen2.5:1.5b` in das Volume `model-data`. Ohne Modell liefert die Handbuchsuche passende Textstellen. Nur der Server veröffentlicht einen Port auf dem Rechner.

#### Server starten und prüfen

Starte Docker Desktop oder Docker Engine mit Compose v2. Du brauchst außerdem Bash, OpenSSL, curl und jq. Führe diese Befehle im Repository-Stamm aus.

```sh
cd backend
docker compose version
bash tool/setup.sh
bash tool/smoke.sh
docker compose ps
```

Beim ersten Start richtet [001-demo.sql](backend/db/001-demo.sql) die leere Datenbank ein. [setup.sh](backend/tool/setup.sh) spielt danach die Migrationen 002 bis 005 ein und legt fehlende Demokonten an. Verwende das Skript auch nach einem Update, damit vorhandene Volumes die neuen Tabellen erhalten.

Der [Smoke-Test](backend/tool/smoke.sh) erwartet zuerst `401` ohne Anmeldung. Mit dem Konto `leitung` prüft er dann, dass beide Standorte jeweils drei Beispieltickets haben. Ein POST auf die schreibgeschützte Übersicht muss `405` liefern. Bei Erfolg endet das Skript mit Exitcode 0.

#### Flutter verbinden

Öffne ein zweites Terminal im Repository-Stamm. Für Android führe zuerst `adb reverse tcp:8082 tcp:8082` aus. Im iOS-Simulator entfällt dieser Schritt. Starte die App im Debug-Modus.

```sh
cd app
flutter pub get
flutter run --dart-define=MEDIFLOW_SYNC=true
```

Melde dich mit einem [Demokonto](#anmeldung-und-rollen) an. Lass den HTTP-Dienst an `127.0.0.1` gebunden. Bei Verbindungsproblemen prüfe im ersten Terminal mit `docker compose logs --tail=40 server`, ob Serverpod bereit ist.

#### Beenden und Daten behalten

Im ersten Terminal im Ordner `backend/` beendet `docker compose --profile ai down` auch einen optional gestarteten Modelldienst. Die benannten Volumes bleiben erhalten. Bewahre `.env` und `.env.accounts` passend zur Datenbank lokal auf und halte beide Dateien aus Git und Protokollen heraus. Entferne auf Android anschließend die Weiterleitung mit `adb reverse --remove tcp:8082`.

Für einen [Offline-Test im Wartezimmer](#wartezimmer-abgleichen) genügt es, nur `server` zu stoppen und wieder zu starten. PostgreSQL läuft dabei weiter.

### Häufige Probleme beim Start

Starte im Ordner [app/](app/) mit diesen drei Befehlen. Vergleiche den bei **Flutter** genannten SDK-Pfad mit IntelliJ und die Geräte-ID mit dem ausgewählten Ziel.

```sh
flutter doctor -v
flutter pub get
flutter devices
```

<details>
<summary><strong>IntelliJ IDEA zeigt keine Flutter-Startoption oder meldet „No pubspec.yaml file found“</strong></summary>

Öffne [app/](app/) als Projekt. Dort liegen [pubspec.yaml](app/pubspec.yaml) und der Einstiegspunkt [lib/main.dart](app/lib/main.dart). Aktiviere unter **Settings → Plugins** die Plugins für Flutter und Dart. Wähle unter **Languages & Frameworks → Flutter** das Flutter-SDK-Verzeichnis. Öffne `lib/main.dart` und starte über den grünen Pfeil neben `main()`. Bei einer eigenen Startkonfiguration verwende den Typ **Flutter** und denselben Einstiegspunkt.

</details>

<details>
<summary><strong>Warum zeigt IntelliJ IDEA „android“ und „gradle“ als weitere Projekte?</strong></summary>

IntelliJ hat `app/android` als Gradle-Projekt verknüpft. Es importiert auch Flutters Build-Logik als eingebundenen Build namens `gradle` (siehe [settings.gradle.kts](app/android/settings.gradle.kts)). Das sind keine zusätzlichen Repositories. Klappe die Einträge ein, wenn sie nur stören. **Unlink Gradle Project** im Gradle-Fenster entfernt die Verknüpfung, löscht aber keine Dateien. Lass sie bestehen, wenn du native **Android App**-Startkonfigurationen in IntelliJ nutzt. `flutter run` aus `app/` braucht diese IDE-Verknüpfung nicht.

</details>

<details>
<summary><strong>Flutter fehlt im Terminal oder die SDK-Version passt nicht</strong></summary>

Bei `flutter: command not found` füge den Ordner `bin` des Flutter-SDK zum Suchpfad `PATH` hinzu. Öffne danach ein neues Terminal und starte IntelliJ neu. Vergleiche `flutter --version` in beiden Terminals. Die [CI](.github/workflows/flutter.yml) verwendet Flutter 3.50.3. Die [festgeschriebenen Pakete](app/pubspec.lock) setzen mindestens Flutter 3.47.0 und Dart 3.13.0 voraus. Nach einem SDK-Wechsel führe `flutter pub get` in `app/` erneut aus. Wenn der Solver `test_api` nennt, prüfe zuerst das aktive Flutter-SDK: `flutter_test` legt die Version fest. Das aktuelle Lockfile enthält `test_api` 0.7.14; ändere es nicht von Hand.

</details>

<details>
<summary><strong>Der Paketdownload scheitert bei jonas_theme</strong></summary>

[Jonas Theme](#jonas-theme-einbinden) kommt über Git aus einem zweiten Repository. Prüfe mit `git --version`, ob Git verfügbar ist, und mit `git ls-remote https://github.com/jonasermert/Blog-App.git HEAD`, ob Git das Repository erreicht. Bei Erfolg erscheint eine Commit-ID mit `HEAD`. Prüfe bei einem Fehler Netzwerk und Git-Zugriff. Wiederhole dann `flutter pub get`. Die festgelegte Revision in der Paketdatei kann unverändert bleiben.

</details>

<details>
<summary><strong>Der Android-Emulator fehlt oder Flutter startet das falsche Gerät</strong></summary>

Starte in Android Studio unter **Device Manager** ein virtuelles Gerät und warte auf den Android-Startbildschirm. Prüfe `adb devices` und `flutter devices`. Bei mehreren Zielen starte beispielsweise `flutter run -d emulator-5554` mit der tatsächlich angezeigten ID. Bei einem USB-Gerät mit dem Status `unauthorized` entsperre das Gerät und bestätige die Debugging-Anfrage für deinen Rechner.

</details>

<details>
<summary><strong>Der Android-Build meldet eine inkompatible Java-Version</strong></summary>

Prüfe unter **Android toolchain** in `flutter doctor -v`, welches Java Flutter verwendet. Vergleiche es mit dem Gradle-JDK in IntelliJ. Der [Android-Build](app/android/app/build.gradle.kts) und die CI verwenden Java 17. Bei einer abweichenden, inkompatiblen Version wähle ein JDK 17 und prüfe die Ausgabe erneut. Bei fehlenden Android-Lizenzen öffne die Lizenzprüfung mit `flutter doctor --android-licenses`.

Bei `required capabilities: [JAVA_COMPILER]` prüfe zusätzlich `javac -version`. Eine Java-Laufzeit kann `java -version` ausführen, obwohl der Compiler fehlt. Wähle ein vollständiges JDK 17. Kontrolliere in `app/android/` mit `./gradlew --version`, welches JDK Gradle tatsächlich nutzt.

Eine Warnung, die `--enable-native-access=ALL-UNNAMED` nennt, ist davon zu unterscheiden: Sie betrifft den Gradle-Start unter neueren JDKs. Beim [lokalen Prüflauf](session-logs/2026-12-22-49.md) setzte der von Flutter generierte, nicht eingecheckte Gradle-Launcher die Option. Für einen reproduzierbaren Start zuerst die JDK-Auswahl prüfen, statt globale JVM-Optionen zu setzen.

</details>

<details>
<summary><strong>Der iOS-Simulator erscheint nicht in der Geräteliste</strong></summary>

Öffne auf macOS Xcode und schließe die Ersteinrichtung ab. Starte den Simulator mit `open -a Simulator`. Zeigt `xcrun simctl list devices available` kein verfügbares iPhone, prüfe unter **Xcode → Settings → Components**, ob eine iOS-Laufzeit installiert ist. Öffne ein simuliertes iPhone, warte auf den Startbildschirm und prüfe `flutter devices` erneut. Wähle das iPhone anschließend in IntelliJ aus.

</details>

<details>
<summary><strong>Die App zeigt die lokale Demo oder meldet „Connection refused“</strong></summary>

Die [Server-Demo](#anmeldung-und-rollen) braucht einen vollständigen Neustart im Debug-Modus. Wähle im Repository-Stammprojekt die IntelliJ-Konfiguration **MediFlow · Server-Demo**, setze in einer eigenen Flutter-Konfiguration **Additional run args** auf `--dart-define=MEDIFLOW_SYNC=true` oder starte in `app/` mit `flutter run --dart-define=MEDIFLOW_SYNC=true`. Ein Hot Reload übernimmt diesen Startparameter nicht. Auf der Anmeldeseite muss **Praxiszugang · Server-Demo** stehen.

Prüfe bei Verbindungsfehlern im Ordner `backend/` zuerst `docker compose ps` und `bash tool/smoke.sh`. Wenn der Test erfolgreich ist, richte für Android mit `adb reverse tcp:8082 tcp:8082` die Weiterleitung erneut ein. Für den iOS-Simulator entfällt dieser Schritt. Die lokale Demo funktioniert ohne Server.

</details>

<details>
<summary><strong>Der Build stoppt bei „:jni:configureCMakeDebug“</strong></summary>

Wenn Gradle eine fehlende CMake-Version nennt, öffne in Android Studio **SDK Manager → SDK Tools → Show Package Details**. Wähle die angeforderte Version von CMake und bei Bedarf **NDK (Side by side)** aus. Im lokalen Prüflauf verlangte das Modul `jni` CMake 3.22.1. Prüfe die Lizenzhinweise und starte den Build nach der Installation neu. [Android-Anleitung zu NDK und CMake](https://developer.android.com/studio/projects/install-ndk)

</details>

<details>
<summary><strong>„Applies the Kotlin Gradle Plugin“ beim Android-Build</strong></summary>

Das Projekt verwendet **Built-in Kotlin** des Android Gradle Plugin 9.3.1. Dessen Standardversion Kotlin 2.2.10 lag im [geprüften Debug-Build](session-logs/2026-12-22-49.md) unter Flutters Mindestversion 2.2.20. [settings.gradle.kts](app/android/settings.gradle.kts) legt deshalb Kotlin **2.3.20** mit `apply false` fest, ohne das separate Kotlin-Android-Plugin im App-Modul anzuwenden. Aktualisiere auf den aktuellen Projektstand, statt die Flutter-Versionsprüfung zu überspringen. Das [App-Modul](app/android/app/build.gradle.kts) verwendet weiterhin JVM 17.

1. Beende die laufende App. Prüfe, ob IntelliJ `app/lib/main.dart` als Flutter-Einstieg verwendet. Vergleiche `flutter --version` mit der oben genannten CI-Version.
2. Starte aus `app/` einen neuen Build.

```sh
flutter pub get
flutter build apk --debug --dart-define=MEDIFLOW_SYNC=true
```

3. Prüfe, ob die Debug-APK ohne die Warnung für das Modul `app` gebaut wird. Erscheint die Meldung weiterhin, kontrolliere in der genannten Gradle-Datei, ob `org.jetbrains.kotlin.android` oder `kotlin-android` noch angewendet wird. Nennt Flutter stattdessen ein Drittanbieter-Plugin, prüfe dessen Version mit `flutter pub outdated` und die Hinweise zur [Flutter-Migration](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers).

</details>

<details>
<summary><strong>macOS meldet „zsh: command not found: adb“ oder die Geräteverbindung bricht ab</strong></summary>

Flutter kann den Emulator erkennen, obwohl die Shell `adb` nicht findet. Prüfe den Android-SDK-Pfad mit `flutter doctor -v` und installiere bei Bedarf die [Android SDK Platform-Tools](https://developer.android.com/tools/adb) im SDK Manager. Bei der üblichen macOS-Installation helfen im aktuellen Terminal diese Befehle. Passe die erste Zeile an, wenn dein SDK woanders liegt.

```sh
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$ANDROID_HOME/platform-tools:$PATH"
adb version
adb devices
```

Übernimm nach erfolgreicher Prüfung die beiden `export`-Zeilen einmalig in `~/.zshrc`. Sobald das Ziel den Status `device` hat, führe für die Server-Demo `adb reverse tcp:8082 tcp:8082` aus. Bei mehreren Geräten nutze beispielsweise `adb -s emulator-5554 reverse tcp:8082 tcp:8082` mit deiner Geräte-ID. Nach `Lost connection to device` prüfe den Gerätestatus und starte die App erneut. Der iOS-Simulator braucht kein ADB.

</details>

<details>
<summary><strong>Beim Serverstart erscheint „curl: (52) Empty reply from server“</strong></summary>

Der Container kann bereits laufen, während Serverpod noch startet. Der [Smoke-Test](backend/tool/smoke.sh) wiederholt die erste Anfrage. Erscheint anschließend `true` und endet das Skript mit Exitcode 0, war die Prüfung erfolgreich. Bleibt der Fehler bestehen, prüfe in `backend/` mit `docker compose ps` und `docker compose logs --tail=50 server` den Dienst. Wiederhole anschließend `bash tool/smoke.sh`. Veröffentliche keine unbereinigten Logs.

</details>

<details>
<summary><strong>Drift meldet mehrere Instanzen von „Practice“</strong></summary>

[Mitte und Nord sowie lokale Demo und Server-Demo verwenden getrennte Dateien](app/lib/data/practice.dart). Die Präsentation nutzt eigene Datenbanken im Arbeitsspeicher. Drift meldete dabei mehrere Instanzen derselben Klasse, obwohl sie getrennte Datenbanken verwenden. Die App [unterdrückt diese Debug-Warnung beim Start](app/lib/main.dart); Dateien und Schema bleiben unverändert. Erscheint sie beim App-Start weiterhin, beende die App vollständig und starte den aktuellen Projektstand. Bei unerwarteten Datenänderungen prüfe trotzdem, ob derselbe Dateipfad mehrfach geöffnet wird.

</details>

<details>
<summary><strong>„Golden … charts.png: Pixel test failed“ bei flutter test</strong></summary>

Der [Diagrammtest](app/test/charts_test.dart) vergleicht ein gerendertes Widget mit dem [Referenzbild](app/test/goldens/charts.png). Ein Lauf meldete 3.537 abweichende Pixel (2,46 %). Das betrifft den Bildvergleich der Flutter-App und ist unabhängig von der Kotlin-Warnung und den README-Grafiken.

Führe in `app/` gezielt `flutter test test/charts_test.dart` aus. Vergleiche bei einem Fehler die erzeugten Bilder unter `test/failures/` und prüfe Flutter-Version und Betriebssystem. Die [Flutter-Dokumentation](https://api.flutter.dev/flutter/flutter_test/matchesGoldenFile.html) beschreibt mögliche Unterschiede beim Rendern von Schrift. Aktualisiere das Referenzbild nur nach Sichtprüfung einer beabsichtigten Änderung.

</details>

Weitere Hilfe bieten die Flutter-Anleitungen zu [IntelliJ IDEA](https://docs.flutter.dev/tools/android-studio), [Android](https://docs.flutter.dev/platform-integration/android/setup) und [iOS](https://docs.flutter.dev/platform-integration/ios/setup).

### Anmeldung und Rollen

Starte zunächst die [Server-Demo mit Docker Compose](#docker-und-docker-compose). Dort findest du die Voraussetzungen, den Smoke-Test und den Startbefehl für Flutter.

**So erkennst du die Server-Demo**

<p align="center">
  <img src="docs/screenshots/server-login.webp" width="270" alt="MediFlow auf dem iPhone mit dem Praxiszugang zur Server-Demo, leeren Feldern für Benutzername und Passwort sowie den Schaltflächen Anmelden und Präsentation starten">
</p>

Erscheint **Praxiszugang · Server-Demo**, ist die App mit der Server-Option gestartet. Über **Anmelden** prüfst du den Zugang zum Dienst. **Präsentation starten** öffnet den geführten Rundgang ohne Konto. Wenn du stattdessen eine Rolle auswählen kannst, prüfe die [Startkonfiguration](#häufige-probleme-beim-start).

Die Einrichtung erzeugt die vier Passwörter beim ersten Start in `backend/.env.accounts`. Öffne die Datei lokal und verwende den Wert rechts vom Gleichheitszeichen für das gewählte Konto. Halte die Datei aus Commits, Screenshots und Protokollen heraus.

| Benutzername | Rolle | Standort | Was du ausprobieren kannst |
|---|---|---|---|
| `mitte` | Empfang | Nürnberg Mitte | A12 aufrufen und einen Termin vormerken |
| `nord` | Empfang | Nürnberg Nord | Eigene Warteliste öffnen und nur freie Zeiten in Nord sehen |
| `leitung` | Praxisleitung | Beide | Standorte wechseln und freie Zeiten vergleichen |
| `gast` | Gast | Nürnberg Mitte | Nur die Anzahl wartender, aufgerufener und erledigter Tickets abrufen |

**Konten und Rechte** findest du in der Server-Demo als `leitung` auf der Übersicht. Lege ein synthetisches Konto für den Empfang in Nord an. Melde dich auf einem zweiten Gerät damit an und ändere anschließend den Standort auf Mitte. Die bisherige Serversitzung endet. Nach der nächsten Anmeldung ist nur Mitte verfügbar. Bei einer Deaktivierung bleibt die Anmeldung gesperrt. Offline kann die App die Sperre erst beim nächsten Serverkontakt oder spätestens zum lokalen Sitzungsende erkennen. Die [Verwaltungsansicht](app/lib/features/accounts.dart) und der [Server](backend/bin/accounts_route.dart) sperren Änderungen am eigenen Konto.

**Android-Emulator · Vom neuen Konto zur passenden Ansicht.** Die Praxisleitung legt unter **Konten und Rechte → Konto anlegen** `demo-empfang-nord` mit der Rolle **Empfang** und dem Standort **Nürnberg Nord** an (links). Die Kontenliste zeigt das aktive Empfangskonto und das separat angelegte Konto `demo-gast-nord` (Mitte). Nach der Anmeldung sieht der Gast nur die anonymen Wartezimmerzahlen für Nord, keine Profile oder Termine (rechts).

<p align="center">
  <img src="docs/screenshots/android-account-form.webp" width="220" alt="Konto anlegen: demo-empfang-nord mit Rolle Empfang, Standort Nürnberg Nord und leerem Passwortfeld">
  <img src="docs/screenshots/android-account-list.webp" width="220" alt="Konten und Rechte: demo-empfang-nord und demo-gast-nord sind beide aktiv und Nürnberg Nord zugeordnet">
  <img src="docs/screenshots/android-account-guest.webp" width="220" alt="Gastansicht für Nürnberg Nord: nur die Anzahl wartender, aufgerufener und erledigter Tickets">
</p>

Die App übernimmt Rolle und Standorte beim Anmelden vom Server. **Eine Sitzung dauert 30 Minuten.** Das Token bleibt im Arbeitsspeicher. Beim Neustart ist eine neue Anmeldung erforderlich. Beim Zurückkehren in die App wird die Sitzung erneut geprüft. Bei einem Netzausfall können angemeldete Mitarbeitende bis zum Ablauf lokal weiterarbeiten. Abmelden sperrt die App sofort. Ist der Dienst erreichbar, widerruft er die Sitzung auch auf dem Server. Andernfalls läuft sie dort zum ursprünglichen Zeitpunkt ab.

**Beim Umstieg von PR 11** behält die Server-Demo die bisherigen Standortdateien einschließlich offener Reservierungen. Die lokale Demo startet mit eigenen Dateien und getrennten Erinnerungen. Der [Dienst](backend/README.md) verwendet HTTP auf dem lokalen Rechner. Lass ihn an `127.0.0.1` gebunden.

### Praxisassistent mit Quellen

**A-01 · Bleibt der Beleg unverändert?** Ein fehlerhafter Adapter darf weder einen Satz umschreiben noch Nord durch Mitte ersetzen. Bei einem solchen Versuch liefert die Anwendung `unavailable` mit den ursprünglichen Auszügen. Auch die nächste Suche muss unverändert sein. Bei Abweichungen die Freigabe stoppen und den Generator deaktivieren. Die [sechs Offline-Fälle](backend/tool/check_assistant_evidence.dart) laufen mit `cd backend && dart tool/check_assistant_evidence.dart`. [Prüfprotokoll und Grenzen](session-logs/2026-12-22-assistant-evidence.md).

**„Wann wird die Post abgeholt?“** Dieselbe Frage hat je nach Standort eine andere Antwort. Der Assistent durchsucht elf Abschnitte im [fiktiven Praxishandbuch](backend/knowledge/handbook.json). Öffne unter der Antwort die **Quelle**, um den vollständigen Abschnitt mit Standort, Kennung und Versionsdatum zu lesen. Die verwendeten Sätze sind hervorgehoben.

| Frage | Anmeldung und Standort | Erwarteter Beleg |
|---|---|---|
| Wann wird die Post abgeholt? | `mitte` | M-02 · 13:30 Uhr |
| Wann wird die Post abgeholt? | `nord` | N-02 · 14:30 Uhr |
| Wer prüft den Monatsbericht? | `leitung` | L-01 · Praxisleitung |
| Wer prüft den Monatsbericht? | `mitte` oder `nord` | Kein passender Beleg |
| Wo ist die Bushaltestelle? | Jedes Praxiskonto | Kein passender Beleg |

**So probierst du die lokale KI aus.** Starte im Repository-Stamm mit den [Voraussetzungen der Server-Demo](#docker-und-docker-compose). Die Einrichtung lädt einmalig den Ollama-Container und das Sprachmodell [Qwen2.5 1.5B](https://ollama.com/library/qwen2.5:1.5b). Im iOS-Simulator entfällt der `adb`-Befehl.

```sh
(cd backend && MEDIFLOW_AI=true bash tool/setup.sh && bash tool/smoke.sh)
adb reverse tcp:8082 tcp:8082
cd app
flutter pub get
flutter run --dart-define=MEDIFLOW_SYNC=true
```

1. Melde dich mit `leitung` und dem lokal erzeugten Passwort an. Öffne **Praxisübersicht → Praxisassistent** und tippe auf die erste Beispielfrage.
2. Klappe **Quelle · M-02** auf. Gehe zurück, wechsle in der Übersicht nach **Nürnberg Nord** und stelle dieselbe Frage erneut. Jetzt gilt **N-02**.
3. Probiere eine eigene Frage mit höchstens 240 Zeichen aus. **Verlauf löschen** entfernt die sichtbaren Fragen und Antworten. Der Verlauf bleibt nur in dieser Ansicht. Jede Anfrage enthält ausschließlich die aktuelle Frage und den gewählten Standort als Nutzdaten.

**So liest du das Ergebnis.** Bei **Lokale KI** stellt das Modell die Antwort aus wörtlich belegten Sätzen zusammen. Beim normalen [Serverstart](#docker-und-docker-compose) erhältst du unter **Dokumentensuche** die vollständigen Treffer. Ist das Modell nicht erreichbar oder liefert es unbelegte Sätze, erscheinen gekennzeichnete Originalauszüge. Ohne passenden Abschnitt entfällt der Modellaufruf. Die freie lokale Demo und der Gastzugang haben keinen Zugriff.

Der Assistent beantwortet organisatorische Fragen auf Deutsch. Verwende ausschließlich fiktive Angaben. [Technischer Ablauf und Grenzen](docs/architecture.md#practice-assistant) · [Dienst starten und beenden](backend/README.md#local-assistant)

### Wartezimmer abgleichen

**Patienten-Check-in** · Unter „Zur Warteliste“ den Check-in öffnen, ein synthetisches Profil suchen und einen Wartebereich wählen. Die App schlägt den ersten geplanten lokalen oder bestätigten Termin des Berliner Tages vor. Für einen Spontanbesuch „Ohne Termin“ auswählen. Die Aufrufnummer begleitet den Besuch über Aufruf und Behandlung bis zum Abschluss. Solange jemand wartet, lässt sich die Ankunft zurücknehmen.

[Drift](app/lib/data/visits.dart) speichert Ankunft und Terminfortschritt in derselben Transaktion. Ein eindeutiger Index verhindert zwei aktive Besuche für dasselbe lokale Profil. Die [Bedienoberfläche](app/lib/features/waiting_room/check_in.dart) zeigt nach dem Einchecken ausschließlich die Aufrufnummer und organisatorische Angaben. Die drei bestehenden Beispieltickets bleiben separat.

**Dynamisches Wartezimmer** · Der Empfang kann Besuche verschieben, organisatorisch vorziehen, erneut aufrufen oder als nicht erschienen markieren. Die Anzeige zählt die seit dem Check-in verstrichenen Minuten. Der Durchschnitt umfasst nur aktuell wartende Check-ins. Die Reihenfolge folgt Vorrang und Ankunft. Die App bewertet keine medizinische Dringlichkeit.

In der Serverdemo fragt die App auf Übersicht und Wartezimmer nach jeweils acht Sekunden erneut [Serverpod](backend/bin/visits_route.dart) ab. Beim [Abgleich](app/lib/data/visit_sync.dart) gehen nur Standort, zufällige Besuchs-ID, Ankunft, Bereich, Status, Vorrang, Aufrufzahl und Revision an den Server. Bei konkurrierenden Änderungen zeigt die App beide Stände. Erst die bewusste Übernahme ersetzt die lokale Fassung. Der Abgleich ist seitenweise und für kleine Demo-Datenbestände ausgelegt.

Die [Server-Demo](#anmeldung-und-rollen) gleicht Ticketcode, Standort, Status und Version ab. Dieselbe Startoption aktiviert die [Terminreservierung](#termine-reservieren). Profile, Termintitel, Team und Aufgaben bleiben lokal.

1. Melde dich als `mitte` an und öffne die Warteliste. Warte auf **Warteliste abgeglichen**.
2. Stoppe in einem zweiten Terminal im Ordner `backend/` den Dienst mit `docker compose stop server`. Rufe ein Ticket auf. Die App speichert die Änderung lokal und zeigt den nächsten Versuch an.
3. Starte den Dienst mit `docker compose start server`. Die App versucht den Abgleich automatisch erneut. **Jetzt abgleichen** startet ihn sofort.
4. Bei unterschiedlichen Änderungen am selben Ticket zeigt die App beide Stände. Mit **Server übernehmen** verwirfst du die lokale Änderung. **Lokal behalten** sendet deine Auswahl mit der zuletzt gesehenen Serverversion. Eine [Anleitung zum Nachstellen eines Konflikts](backend/README.md#conflict-demo) zeigt den Ablauf mit einem Gerät.

Die [CI-Prüfung mit zwei Flutter-Clients](app/tool/server_sync_test.dart) nutzt eine eigene Testdatenbank.

Über **Synchronisierung** in der Praxisübersicht siehst du den Abgleich der Warteliste für den aktiven Standort sowie offene Termin-Anfragen und Absagen für die freigegebenen Standorte. Die letzte erfolgreiche Übertragung wird lokal je Standort gespeichert. Termintitel und Profile werden in dieser Ansicht nicht angezeigt; Gäste haben keinen Zugriff.

### Digitale Schichtübergabe

**Übersicht → Schichtübergabe** öffnet die Vorschau am aktuellen Standort. Sie enthält offene Aufgaben samt Zuständigkeit, ausstehende Bestätigungen, laufende Besuche und Abgleichkonflikte. Empfang und Praxisleitung können eine kurze Notiz ergänzen. Unter „Verlauf“ lässt sich eine gespeicherte Übergabe aufklappen und genau einmal bestätigen.

![Die App prüft die Vorschau vor dem Speichern der Übergabe.](docs/uml/handover-de.svg)

[Mermaid-Quelle](docs/uml/handover-de.mmd)

Der [Drift-Speicher](app/lib/data/handover.dart) liest die offenen Punkte beim Speichern in derselben Transaktion erneut. Bei Änderungen muss der Empfang die aktualisierte Vorschau prüfen. Eine Bestätigung setzt Zeitpunkt und Konto beziehungsweise lokale Rolle nur bei noch offener Übernahme. Sie schließt keine Aufgabe und verändert keinen Besuch. Der Verlauf bleibt am **selben Gerät und Standort**, auch in der Serverdemo. Nur synthetische Notizen verwenden.

### Termine reservieren

1. Starte die [Server-Demo](#docker-und-docker-compose). Melde dich als `leitung` an. Öffne den Kalender unter **Termine** und wähle einen zukünftigen Tag. Die beiden Standortkarten zeigen an, wie viele halbstündige Zeiten zwischen 08:00 und 18:00 Uhr frei sind. Mit einem Tipp auf eine Karte wechselst du den aktiven Standort der App.
2. Tippe auf **Termin anlegen** oder im Profil auf **Termin planen**. Mit **Vormerken** speicherst du den Termin zuerst auf dem Gerät. Erst **Bestätigt** bedeutet, dass der Server die Zeit vergeben hat. Die Buchung aus dem Profil bleibt dem gewählten Profil und Standort zugeordnet.
3. Ohne Verbindung zeigt die App den Gerätestand an. Vorgemerkte Termine und Absagen überstehen einen Neustart. Nach der Anmeldung holt die App den Abgleich für die freigegebenen Standorte nach.
4. Bei **Zeit bereits belegt** oder **Zeit verstrichen** führt **Neue Zeit wählen** zur Ersatzauswahl. Titel und Profil bleiben erhalten. Eine ausstehende Absage gibt das Zeitfenster lokal erst nach der Serverantwort frei.

**Android-Emulator · Vom Demoprofil zum bestätigten Kalendertermin.** Mit `demo-empfang-nord` unter **Patienten → Demoprofil anlegen** das fiktive Profil **Nora Demo** speichern. Im Profil **Termin planen** öffnen, den Tag und 09:30 Uhr wählen und auf **Vormerken** tippen (links). Nach der Serverzusage steht im Profil **Bestätigt** (Mitte). Unter **Termine** zeigt der 23.12.2026 beide bestätigten Buchungen für Nord: Nora Demo um 09:30 Uhr und Sam Demo um 10:30 Uhr. Von 20 Zeitfenstern bleiben 18 frei (rechts).

<p align="center">
  <img src="docs/screenshots/android-appointment-form.webp" width="220" alt="Terminplanung für Nora Demo in Nürnberg Nord: 09:30 Uhr ist ausgewählt, der Termin ist noch nicht vorgemerkt">
  <img src="docs/screenshots/android-appointment-profile.webp" width="220" alt="Demoprofil von Nora Demo mit dem bestätigten Termin von 09:30 bis 10:00 Uhr">
  <img src="docs/screenshots/android-appointment-calendar.webp" width="220" alt="Kalender für Nürnberg Nord mit zwei bestätigten Terminen und 18 freien Zeitfenstern am 23.12.2026">
</p>

Ohne Serveroption bleiben Buchungen **Nur lokal**. Für ältere lokale Einträge in den Standortdateien der Server-Demo kannst du bei zukünftigen Terminen **Bestätigung anfragen** wählen. Aktiviere Erinnerungen nach der Bestätigung erneut. Die Wochenübersicht zählt lokale und bestätigte Termine.

Der Server verarbeitet Standort, Zeitfenster, Aktion und eine zufällige Kennung. Andere Geräte sehen ausschließlich belegte Zeiten. Die [Anleitung zum Doppelbuchungstest](backend/README.md#appointment-demo) zeigt den Ablauf an zwei Empfangsplätzen.

### Praxiszeit und Testmatrix

**Alle Termine beziehen sich auf Nürnberg (`Europe/Berlin`).** Ein Termin am 1. Juli um 08:00 Uhr bleibt in der App auch dann bei 08:00 Uhr, wenn das Handy auf Los Angeles eingestellt ist. Dort ist es zu diesem Zeitpunkt noch 23:00 Uhr am Vortag. Der Kalender folgt in der Ansicht **Heute** dem Tageswechsel in Nürnberg. Ein ausdrücklich ausgewähltes Datum bleibt geöffnet.

Lokal sind je Mitarbeitendem 30 oder 60 Minuten möglich, auch als Serie. Bei Serverbuchungen ist jeder Standort eine eigene buchbare Ressource. Pro Standort gibt es täglich **20 Termine mit je 30 Minuten**, beginnend um 08:00 Uhr. Der letzte Termin beginnt um 17:30 Uhr und endet um 18:00 Uhr. Die Demo kennt keine Feiertagssperren. Diese Annahmen dienen dem Beispiel und beschreiben keine tatsächlichen Öffnungszeiten des Medic-Centers.

| Fall | Erwartetes Ergebnis |
|---|---|
| 29. März 2026 · Beginn der Sommerzeit | Der Tag dauert 23 Stunden. 08:00 Uhr in Nürnberg entspricht 06:00 UTC. |
| 25. Oktober 2026 · Ende der Sommerzeit | Der Tag dauert 25 Stunden. 08:00 Uhr in Nürnberg entspricht 07:00 UTC. |
| Tagesgrenze | Der erste Zeitpunkt des Tages gehört dazu. Die nächste Mitternacht zählt zum Folgetag. |
| Offener Buchungsdialog | Punkt 08:00 Uhr fällt die Auswahl 08:00 weg. Die Datenbank prüft neue und verschobene Termine erneut. |
| Gerät im Ausland | Kalenderdatum, Zeitfenster und übertragener Buchungsschlüssel bleiben unabhängig von der Gerätezeitzone gleich. |

Die [vollständige Testmatrix](docs/booking-time.md) enthält konkrete UTC-Zeitpunkte, Grenzfälle und den lokalen Testbefehl. Die [CI](.github/workflows/flutter.yml) führt die Tests in UTC, Berlin, Los Angeles und Tokio aus.

### Projektstruktur

![MediFlow mit 358 Dateien. Die größten Kreise zeigen app mit 137 und docs mit 110 Dateien.](docs/project-map-de.svg)

Die Kreisfläche zeigt die Anzahl der Dateien einschließlich aller Unterordner. [`app/`](app/) enthält die meisten Dateien, [`docs/`](docs/) belegt mit 1,53 MB den meisten Speicher. Die Tabelle links zeigt beide Werte. Der Kreis `/` fasst die drei Dateien direkt im Stammverzeichnis zusammen.

[Stand nach PR #50](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/tree/c89e178422c475f875de8e59b3e7041e5c793805) · 358 versionierte Dateien · 2.716.768 Bytes

[`app/`](app/) · [`backend/`](backend/) · [`docs/`](docs/) · [`benchmarks/`](benchmarks/) · [`session-logs/`](session-logs/) · [`tool/`](tool/) · [`agents/`](agents/) · [`.github/`](.github/)

### API-Schnittstellen und Endpunkte

Die [Serverpod-Demo](backend/bin/main.dart) bietet unter `http://127.0.0.1:8082` neun Pfade mit 13 HTTP-Operationen an. Ein Klick auf Methode und Pfad öffnet die Implementierung. Lokale Demo und Präsentation funktionieren ohne diesen Server.

Der [Flutter-Client](app/lib/data/demo_http.dart) sendet bei POST einen JSON-Body. Nach der Anmeldung überträgt er bei jedem Aufruf `Authorization: Bearer <token>`. Die Angabe **Alle** schließt angemeldete Gäste ein. **Team** umfasst Empfang und Praxisleitung. Der [Server](backend/bin/access.dart) prüft die Standortrechte. Nur die Leitung darf auf beide Standorte `center` und `north` zugreifen.

| Methode und Pfad | Zugriff | Abfrage oder JSON-Felder | Ergebnis |
|---|---|---|---|
| [`POST /api/login`](backend/bin/access.dart) | Ohne Sitzung | `username`, `password` | Token, Benutzername, Rolle, Standorte und `expiresAt` |
| [`GET /api/session`](backend/bin/access.dart) | Alle | — | Aktuelles Konto und Ablaufzeit |
| [`POST /api/logout`](backend/bin/access.dart) | Alle | `{}` | Beendet die aktuelle Sitzung. `signedOut` ist `true`. |
| [`GET /api/summary`](backend/bin/main.dart) | Alle | — | Anzahl der Beispieltickets je Status und freigegebenem Standort |
| [`GET /api/queue`](backend/bin/queue_route.dart) | Team | `?site=center` | Beispieltickets mit Code, Status und Version |
| [`POST /api/queue`](backend/bin/queue_route.dart) | Team | `site`, `code`, `stage`, `version` | Aktualisiertes Ticket oder `409` mit dem Serverstand |
| [`GET /api/visits`](backend/bin/visits_route.dart) | Team | `?site=center`, optional `after` | Bis zu 12 Besuche nach ID sortiert |
| [`POST /api/visits`](backend/bin/visits_route.dart) | Team | `site`, `id`, `arrived`, `area`, `stage`, `priority`, `calls`, `revision` | Besuch mit Serverrevision oder `409` bei abweichendem Stand |
| [`GET /api/reservations`](backend/bin/reservations_route.dart) | Team | `?day=YYYY-MM-DD` | Belegte Zeiten der erlaubten Standorte ohne Anfrage-IDs |
| [`POST /api/reservations`](backend/bin/reservations_route.dart) | Team | `site`, `id`, `slot`, `action` (`reserve` / `cancel`) | Bestätigung oder Absage. `409` bei belegter oder vergangener Zeit, `422` bei falscher ID-Zuordnung. |
| [`POST /api/assistant`](backend/bin/assistant_route.dart) | Team | `site`, `question` (max. 240 Zeichen) | `mode` und `sources`. Ohne Treffer gilt `mode = none`. |
| [`GET /api/accounts`](backend/bin/accounts_route.dart) | Leitung | Optional `?after=mitte` | Bis zu 20 Konten und `more` für weitere Seiten |
| [`POST /api/accounts`](backend/bin/accounts_route.dart) | Leitung | `username`, `role`, `scope` plus `password` zum Anlegen oder `active`, `revision` zum Ändern | `saved` oder `409` bei Duplikat, veralteter Revision oder Selbständerung |

**Einen Check-in nachverfolgen.** Ein neuer Besuch beginnt mit `revision = 0`. Der erste erfolgreiche Upload liefert Revision 1. Bei der nächsten Änderung sendet die App diese Revision zurück. Für die nächste Seite übergibt sie die letzte Besuchs-ID als `after`. Das [Datenbankbeispiel](#zwei-geräte-ändern-denselben-besuch) erklärt, wie ein Konflikt zwischen zwei Geräten entsteht. Der separate Endpunkt `/api/queue` verwaltet ausschließlich die drei Beispieltickets.

**Fehler einordnen.** Eine ungültige oder abgelaufene Sitzung führt zu `401`, fehlende Rollen- oder Standortrechte zu `403`. Eine Reservierung benötigt eine ID aus 32 Hexadezimalzeichen (0–9 und a–f) und die Berliner Ortszeit, etwa `2032-01-05T09:00`. Bei einem Wechsel des Zeitfensters braucht die App eine neue ID. Die [Backend-Anleitung](backend/README.md) beschreibt Einrichtung und lokale Tests.

### Datenbanken

**Wie kann der Empfang in Mitte einen Besuch auf zwei Geräten sehen, obwohl das Profil auf dem ersten Gerät bleibt?** Beim Check-in erhält der Besuch eine eigene zufällige ID. Die App speichert die Verknüpfung zum Profil in SQLite. In der Server-Demo erkennen die Geräte denselben Besuch an der Kombination aus Standort und Besuchs-ID.

| Aufgabe | SQLite auf dem Gerät | PostgreSQL im Backend |
|---|---|---|
| Besuch aufrufen | `visits` mit optionalem Profil und Termin | `demo_visits` mit dem Schlüssel `(site, id)` |
| Termin reservieren | `appointments` mit Titel, Profil und ggf. Anfrage-ID | `demo_reservations` mit `request_id`, Standort, Zeitfenster und Ergebnis |
| Beispielticket ändern | `tickets` mit Ticketcode und ausstehenden Änderungen | `demo_tickets` mit dem Schlüssel `(site, code)` und einer Version |
| Schicht übergeben | `handovers` mit Notiz, Momentaufnahme und Bestätigung | Die Übergabe bleibt auf dem Empfangsgerät. |

#### SQLite und Drift beim Check-in

[Practice.open](app/lib/data/practice.dart) öffnet je Standort und Betriebsart eine eigene SQLite-Datei. In Mitte nutzt die lokale Demo `mediflow_demo.sqlite` und die Server-Demo `mediflow.sqlite`. In Nord kommt vor der Dateiendung `_north` hinzu. Die [Präsentation](app/lib/features/presentation/run.dart) arbeitet im Arbeitsspeicher. Die Dateien auf dem Gerät sind unverschlüsselt. Verwende nur erfundene Daten.

![ER-Diagramm von SQLite. Termine können einem Profil und einem Teammitglied zugeordnet sein. Besuche können auf ein Profil und einen Termin verweisen.](docs/uml/sqlite-de.svg)

[Mermaid-Quelle](docs/uml/sqlite-de.mmd) · [Tabellen und Migrationen](app/lib/data/practice.dart)

Beide ER-Diagramme zeigen ausgewählte Spalten. **PK** steht für Primärschlüssel, **FK** für Fremdschlüssel und **UK** für einen weiteren eindeutigen Schlüssel. Ein Kreis erlaubt null Zuordnungen, ein Strich steht für eine und der Krähenfuß für viele.

Ein Spontanbesuch hat keine `appointment_id`. Bei einem Besuch mit Termin prüft [checkIn](app/lib/data/visits.dart), ob der Termin heute zum gewählten Profil gehört. Drift setzt den Terminstatus auf `arrived` und legt den Besuch in derselben Transaktion an. Schlägt das Einfügen fehl, nimmt SQLite auch die Statusänderung zurück.

```dart
await customStatement(
  'INSERT INTO visits(patient_id,appointment_id,area,arrived) VALUES(?,?,?,?)',
  [patient, appointment, area.name, now.millisecondsSinceEpoch],
);
```

Die vier Fragezeichen binden die Werte in der Reihenfolge der Liste. `arrived` enthält hier den Ankunftszeitpunkt in Millisekunden seit der Unix-Epoche. Der Besuch beginnt mit `stage = 'waiting'`. Ein [partieller eindeutiger Index](app/lib/data/practice.dart) schützt vor einem doppelten Check-in.

```sql
CREATE UNIQUE INDEX active_patient ON visits(patient_id)
WHERE stage IN ('waiting','called','treating')
```

Für dieselbe Profil-ID darf nur ein Besuch gleichzeitig warten, aufgerufen sein oder behandelt werden. Nach einer Rücknahme (`voided`) bleibt der alte Besuch gespeichert und ein neuer Check-in ist möglich. Der [Check-in-Test](app/test/visits_test.dart) spielt genau diesen Fall durch.

#### Welche Daten verlassen das Gerät?

Die Funktion [visitPayload](app/lib/data/visit_sync.dart) stellt die acht Felder für den Abgleich zusammen.

```dart
Map<String, Object> visitPayload(Site site, Visit v) => {
  'site': site.name,
  'id': v.id,
  'stage': v.stage.name,
  'area': v.area.name,
  'arrived': v.arrived.millisecondsSinceEpoch,
  'priority': v.priority,
  'calls': v.calls,
  'revision': v.revision,
};
```

Wenn ein zweites Gerät diesen Besuch erstmals übernimmt, bleiben `patient_id` und `appointment_id` dort leer. Eine zufällig identische lokale Profilnummer würde sonst zwei verschiedene Personen verbinden. Die lokale `version` schützt vor Änderungen aus einer veralteten Ansicht. Die `revision` beschreibt den zuletzt bekannten Serverstand.

#### PostgreSQL und Serverpod

![ER-Diagramm von PostgreSQL. Jede Sitzung gehört über username genau einem Konto. Ein Konto kann mehrere Sitzungen besitzen.](docs/uml/postgres-de.svg)

[Mermaid-Quelle](docs/uml/postgres-de.mmd) · [Konten und Sitzungen](backend/db/003-accounts.sql) · [Kontoverwaltung](backend/db/004-account-management.sql)

Bevor ein Gerät Besuche für Mitte lesen darf, prüft [Serverpod](backend/bin/access.dart) die Sitzung, das aktive Konto und dessen Rechte. Die [SQL-Migration](backend/db/003-accounts.sql) verknüpft jede Sitzung über `username` mit genau einem Konto.

```sql
CREATE TABLE IF NOT EXISTS demo_sessions (
  token_hash bytea PRIMARY KEY,
  username text NOT NULL REFERENCES demo_accounts(username) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')
);
```

Die Sitzung läuft standardmäßig nach 30 Minuten ab. Beim Löschen des Kontos entfernt PostgreSQL durch `ON DELETE CASCADE` auch dessen Sitzungen. Dieselbe Migration ergänzt anschließend `session_id` als eindeutige UUID. Der Standort in [demo_visits](backend/db/005-visits.sql) dient der Zugriffskontrolle und ist Teil des Besuchsschlüssels. Er ist kein Fremdschlüssel auf ein Konto.

#### Zwei Geräte ändern denselben Besuch

Beide Geräte kennen Revision 1. Gerät A ruft den Besuch auf. Gerät B versucht mit der alten Revision, den Check-in zurückzunehmen. Die [Besuchsroute](backend/bin/visits_route.dart) bindet die mit `@` markierten Parameter über `pg.Sql.named` und prüft die Revision direkt beim Schreiben.

```sql
UPDATE demo_visits SET area=@area,stage=@stage,priority=@priority,calls=@calls,revision=revision+1
WHERE site=@site AND id=@id AND revision=@revision AND arrived=@arrived AND calls<=@calls
AND (stage='waiting' OR (stage='called' AND @stage IN ('called','treating','done','absent'))
OR (stage='treating' AND @stage IN ('treating','done')))
RETURNING *
```

Gerät A erhält durch `RETURNING` den Stand mit Revision 2. Die Änderung von B trifft keine Zeile mehr. Auch der Status schützt den Besuch, denn eine Rücknahme ist nur im Wartezustand zulässig. Die [Route](backend/bin/visits_route.dart) liest den aktuellen Besuch erneut und unterscheidet zwei Fälle.

```dart
final replay = supplied.keys.every(
  (key) => key == 'revision' || supplied[key] == row[key],
);
return _json(replay ? 200 : 409, row);
```

Eine Wiederholung mit denselben Nutzdaten erhält **HTTP 200**, etwa wenn die erste Antwort verloren ging. Die abweichende Rücknahme von B erhält **HTTP 409**. Der Empfang kann beide Fassungen vergleichen. Der [Server-Test](backend/tool/check_visits.sh) prüft Wiederholung, Konflikt und Standortgrenzen.

**Schemaänderungen prüfen.** Das aktuelle Drift-Schema hat Version 13. Version 12 führte Besuche ein, Version 13 ergänzte die Übergaben. Die Tests für [Besuche](app/test/visits_test.dart) und [Übergaben](app/test/handover_test.dart) öffnen ältere Dateien, führen das Upgrade aus und lesen nach erneutem Öffnen die gespeicherten Werte. In PostgreSQL legt [001-demo.sql](backend/db/001-demo.sql) die Basis beim ersten Start an. Das [Setup](backend/tool/setup.sh) wendet die Migrationen 002 bis 005 auch auf bestehende Datenbank-Volumes an.

### Wichtige Codefragmente

**Programmieren ist meine Leidenschaft.** An MediFlow reizt mich besonders die Frage, was passiert, wenn zwei Dinge fast gleichzeitig geschehen. Der Empfang sagt einen Termin ab, während die Zusage noch unterwegs ist. Welche Zeile in der Datenbank darf sich jetzt ändern? Beim Entwickeln mit KI nutze ich solche Gegenbeispiele, um Entwürfe zu hinterfragen und aus einer Annahme einen überprüfbaren Test zu machen. Unter [UML und Code](#uml-und-code) lässt sich dieser Fall bis zur entscheidenden SQL-Bedingung verfolgen.

Der Empfang in Nord öffnet ein Profil, bucht einen Termin und ruft ein Ticket auf. Was passiert auf dem Gerät, und welche Entscheidungen trifft der Server? Die folgenden Ausschnitte stammen direkt aus dem verlinkten Quellcode. [Ein Dart-Skript](tool/check_readme.dart) gleicht beide Sprachfassungen bei jedem Pull Request mit den Quelldateien ab.

#### Warum beginnt der nächste Tag manchmal schon nach 23 Stunden?

Die [Terminregeln](app/lib/domain/booking_schedule.dart) legen Öffnungszeiten und Dauer einmal fest. Die Standortkarten zählen dieselben Zeiten, die der Dialog zur Auswahl anbietet. Ein alternativer Plan mit einem Schließtag und 45-Minuten-Terminen dient ausschließlich als Testfall.

```dart
const appointmentSchedule = BookingSchedule(
  hours: OpeningHours(8 * 60, 18 * 60),
  slotLength: Duration(minutes: 30),
  allowDoubleSlot: true,
);
```

Am 29. März 2026 würde die Rechnung „Mitternacht plus 24 Stunden“ in Nürnberg um 01:00 Uhr am Folgetag landen. Am 25. Oktober würde sie die letzte Stunde auslassen. [PracticeTime.midnight](app/lib/domain/booking_schedule.dart) erhöht deshalb den Kalendertag in der Praxiszeitzone.

```dart
static DateTime midnight(DateTime instant, {int offset = 0}) {
  final day = inBerlin(instant);
  return at(day.year, day.month, day.day + offset);
}
```

Die [Datenbankabfrage](app/lib/data/reservation_store.dart) verwendet beide Mitternächte als Grenzen und bindet die Zeitpunkte als Millisekunden. Mit `start >= ? AND start < ?` kann eine Buchung nur einem Kalendertag zugeordnet sein. Der [Test](app/test/booking_time_test.dart) prüft beide Grenzen bis auf eine Millisekunde.

#### Wie belegt die KI ihre Antwort?

Der Assistent kombiniert Dokumentensuche und Textgenerierung (**Retrieval-Augmented Generation**, kurz RAG). Die [Suche](backend/bin/handbook.dart) beschränkt zuerst die Abschnitte auf Standort und Rolle. Erst dann ermittelt sie, in wie vielen Abschnitten ein Begriff vorkommt.

```dart
final allowed = _sections.where((p) => p.readable(site, manager)).toList();
final frequency = <String, int>{};
for (final section in allowed) {
  for (final word in section.words) {
    frequency[word] = (frequency[word] ?? 0) + 1;
  }
}
```

Begriffe, die nur in wenigen Abschnitten stehen, erhalten mehr Gewicht. Der Vergleich der Wortvektoren liefert bis zu zwei Treffer. Diese Abschnitte und die aktuelle Frage bilden den Kontext für das [lokale Sprachmodell](backend/bin/ollama.dart). Für diese kleine Sammlung reicht eine Suche nach gewichteten Wörtern und hinterlegten Synonymen.

Der [Server](backend/bin/handbook.dart) prüft jeden zurückgegebenen Satz gegen die tatsächlich gefundenen Abschnitte.

```dart
final selected = <Passage, List<String>>{};
for (final quote in quotes) {
  final source = evidence.singleWhere((p) => p.sentences.contains(quote));
  (selected[source] ??= []).add(quote);
}
```

`singleWhere` verlangt genau einen passenden Abschnitt. Eine erfundene Uhrzeit oder eine mehrdeutige Zuordnung verwirft die gesamte Modellantwort. Die App zeigt dann die Originalauszüge an. Diese **extraktive** Variante von RAG macht jede Aussage nachprüfbar. Ob der gewählte Satz die Frage vollständig beantwortet, prüft der Leser am Kontext.

#### Wie bleibt das Profil beim Aufklappen sichtbar?

Die [Kartei](app/lib/features/patients/screen.dart) merkt sich den Suchtext und die ausgewählte Profilnummer unabhängig vom Layout. Der `LayoutBuilder` prüft, wie viel Platz nach der Navigation übrig ist. Ab 640 logischen Pixeln passen Liste und Profil nebeneinander.

```dart
final details = selected == null
    ? null
    : PatientProfile(
        key: ValueKey(selected.id),
        patient: selected,
        onClose: closeProfile,
        onEdit: canEdit ? () => edit(selected) : null,
        onRemove: canEdit ? () => remove(selected) : null,
      );
if (!split) return details ?? list;
```

Auf einem schmalen Display liefert `details ?? list` das gewählte Profil oder die Liste. Beim Wechsel der Breite bleibt dieselbe Profilnummer ausgewählt. `ValueKey` gibt einem anderen Profil einen eigenen Widgetzustand. Der [Widgettest](app/test/directory_test.dart) ändert die Fensterbreite bei geöffnetem Profil.

#### Wer entscheidet über den Zugriff?

Beim Standortwechsel übernimmt der [Riverpod-Controller](app/lib/data/session.dart) die bestehende Rolle und die vom Server erteilte Freigabe. Ein Tipp auf eine Standortkarte kann die Rechte des Kontos damit nicht erweitern.

```dart
void switchSite(Site site) {
  if (state.expired || !state.sites.contains(site)) {
    throw StateError('Keine Standortfreigabe');
  }
  state = Session(site, state.role, grant: state.grant);
}
```

Auch eine direkt an die API geschickte Anfrage durchläuft die [Serverpod-Prüfung](backend/bin/access.dart). Der registrierte `authenticationHandler` lädt das Konto über den Hash des Sitzungstokens und prüft die Ablaufzeit in PostgreSQL.

```dart
final account = session.authenticated;
if (account is! Account) return Response.unauthorized();
if (!allowGuests && !account.canEdit) return Response.forbidden();
return authorized(AccountRequest(account, request));
```

Ohne gültige Sitzung antwortet der Server mit **401**. Ein angemeldeter Gast erhält beim Zugriff auf einzelne Tickets **403**. Anschließend prüfen die [Warteliste](backend/bin/queue_route.dart) und die [Terminroute](backend/bin/reservations_route.dart) den angefragten Standort. Für `nord` bleibt ein Schreibzugriff auf Mitte gesperrt, auch wenn die Anfrage einen gültigen Ticketcode enthält.

<details>
<summary>Wie übersteht ein Ticket einen Verbindungsabbruch?</summary>

[Drift](app/lib/data/practice.dart) schreibt den neuen Status und die Markierung für den nächsten Abgleich im selben SQL-Befehl. Die Parameterliste bindet die Eingabewerte. Ein zwischenzeitlich geänderter Status oder ein offener Konflikt kann das Update verhindern. Der Rückgabewert zeigt, ob genau eine Zeile geändert wurde.

```dart
final changed = await customUpdate(
  'UPDATE tickets SET stage=?, pending=1 WHERE code=?'
  '${expected == null ? '' : ' AND stage=?'}'
  '${protectConflict ? ' AND conflict_stage IS NULL' : ''}',
  variables: [
    Variable.withString(stage),
    Variable.withString(code),
    if (expected != null) Variable.withString(expected),
  ],
);
return changed == 1;
```

Bei der Übertragung prüft [PostgreSQL](backend/bin/queue_route.dart) die erwartete Version im Schreibvorgang.

```sql
UPDATE demo_tickets SET stage=@stage, version=version+1
WHERE site=@site AND code=@code AND version=@version AND stage<>@stage
RETURNING site, code, stage, version
```

Ändern zwei Geräte A13 auf Basis von Version 0, kann nur eines die Version auf 1 setzen. Ein identischer Status gilt beim erneuten Senden als Erfolg. Bei abweichendem Status liefert der Server den aktuellen Stand mit **409**. Der [Test mit zwei Clients](app/tool/server_sync_test.dart) spielt den Konflikt bis zur Auflösung durch.

</details>

<details>
<summary>Wie bleiben Buchungen am richtigen Standort und wie verhindert der Server doppelte Zusagen?</summary>

Vor dem Lesen der vorgemerkten Buchungen prüft der [Synchronisierungsdienst](app/lib/data/reservation_sync.dart), ob der Durchlauf noch zur aktiven Sitzung gehört. Dateien außerhalb der Standortfreigabe überspringt er.

```dart
if (!_active(epoch)) return;
if (!ref.read(sessionProvider).sites.contains(entry.key)) continue;
final requests = await entry.value.reservationRequests(entry.key);
```

Hat die Praxisleitung in Mitte offline einen Termin vorgemerkt und meldet sich anschließend der Empfang Nord an, bleibt die Anfrage in Mitte liegen. Der [Sitzungstest](app/test/session_test.dart) prüft, dass nur die Anfrage für Nord übertragen wird.

Zwei Geräte können trotzdem dieselbe freie Uhrzeit sehen. Der [eindeutige Index](backend/db/002-reservations.sql) in PostgreSQL gilt nur für bestätigte Reservierungen.

```sql
CREATE UNIQUE INDEX IF NOT EXISTS one_active_reservation
  ON demo_reservations (site, slot) WHERE state = 'confirmed';
```

So kann es pro Standort und Zeitfenster nur eine Bestätigung geben. Eine Absage gibt die Zeit wieder frei. Die gespeicherte Kennung verhindert, dass eine verspätete Wiederholung die alte Buchung reaktiviert. Das prüft der [Paralleltest](backend/tool/check_reservations.sh).

</details>

### Jonas Theme einbinden

Die App bezieht [`jonas_theme`](app/pubspec.yaml) aus `jonasermert/Blog-App`, festgepinnt auf den geprüften Commit [`2ce90f66`](https://github.com/jonasermert/Blog-App/tree/2ce90f66c9a9cb406c8fd1bdf929ad43785e3903/packages/jonas_theme). Der zentrale Adapter steht in [`app/lib/main.dart`](app/lib/main.dart#L11-L63): Er liest die Farb- und Texttokens aus `AppTheme.light` oder `AppTheme.dark` und bildet sie auf MediFlows bestehendes `material_ui`-Theme ab. Dazu gehören Farbschema, Hintergrund, AppBar, Eingabefelder, Trennlinien und Schriftfamilie. Die bisherige Kartenform mit 20-Pixel-Rundung bleibt erhalten.

[`MaterialApp`](app/lib/main.dart#L125-L142) erhält beide Themevarianten und verwendet `ThemeMode.system`. Das Betriebssystem wählt daher die passende Palette. Server-, Gast-, Demo- und Fehleransichten verwenden dieselben Theme-Werte. Der [Widgettest](app/test/app_theme_test.dart) prüft beide Paletten, Schriftfamilie, Kartenstil und Systemmodus.

Das Klassendiagramm zeigt, wie die Jonas-Tokens in das Theme der bestehenden Widgets gelangen. Das Sequenzdiagramm zeigt die Erstellung beider Varianten und die Auswahl zur Laufzeit.

![Der Adapter überträgt Farben und Texte von Jonas Theme auf die Widgets.](docs/uml/theme-adapter-de.svg)

[Mermaid-Quelle](docs/uml/theme-adapter-de.mmd)

![Das Betriebssystem wählt beim Start zwischen den beiden vorbereiteten Themes.](docs/uml/theme-de.svg)

[Mermaid-Quelle](docs/uml/theme-de.mmd)

Der Adapter übersetzt die beiden Jonas-Paletten und ihre Texttokens in Typen, die MediFlow bereits verwendet:

[Der Theme-Adapter](app/lib/main.dart):

```dart
ThemeData _appTheme(Brightness brightness) {
  final source = brightness == Brightness.light
      ? jonas_theme.AppTheme.light
      : jonas_theme.AppTheme.dark;
  final colors = source.extension<jonas_theme.TwColorExtension>()!;
  final text = source.extension<jonas_theme.TwTextExtension>()!;
```

Beide Varianten werden an die App übergeben; `ThemeMode.system` folgt der Geräteeinstellung:

[Die Theme-Auswahl](app/lib/main.dart):

```dart
theme: _lightTheme,
darkTheme: _darkTheme,
themeMode: ThemeMode.system,
```

`jonas_theme` nutzt eigene Flutter-Material-Typen, während MediFlow `material_ui` verwendet. Deshalb können Jonas-ThemeExtensions sowie `TwButton` und `TwCard` nicht direkt eingesetzt werden; vorhandene Widgets erhalten stattdessen die angepassten globalen Theme-Daten. Das Paket nennt `Inter` als Schriftfamilie, enthält aber keine Schriftdatei. Ohne separat registrierte Schrift greift Flutter auf den Plattform-Fallback zurück.

### UML und Code

**Farblegende** · Auf weißem Grund stehen blaue Kästchen für reguläre Schritte, grüne für erfolgreiche Ergebnisse und rote für Konflikte, Ablehnungen oder nötige Wiederholungen. Die Beschriftung erklärt das Ergebnis auch ohne Farbe.

**Was passiert nach dem Tipp auf „09:00 vormerken“?** Das Klassendiagramm zeigt, welche Implementierung die App aufruft. Die Sequenzdiagramme liest du von oben nach unten. Das Zustandsdiagramm zeigt, welche Antworten einen Termin noch ändern dürfen. Die Namen im Diagramm findest du im Dart-Code wieder.

| Frage | UML |
|---|---|
| [Welche Teile der App laufen in der Präsentation?](#eine-schnittstelle-für-präsentation-und-serverbetrieb) | Klassendiagramm |
| [Was bleibt beim Wechsel von 09:00 auf 09:30 Uhr erhalten?](#ein-termin-mit-zwei-anfrage-ids) | Sequenzdiagramm |
| [Kann eine späte Zusage eine Absage rückgängig machen?](#absage-und-verspätete-zusage) | Zustandsdiagramm |
| [Welchen Status übernimmt die Warteliste?](#rückgängig-während-des-uploads) | Sequenzdiagramm |
| [Wem darf der Assistent eine verspätete Antwort zeigen?](#antwort-nach-einem-standortwechsel) | Sequenzdiagramm |

#### Eine Schnittstelle für Präsentation und Serverbetrieb

Für die Präsentation möchte ich den Konflikt jedes Mal vorführen können. Dazu tausche ich die Implementierung von [`ReservationApi`](app/lib/data/reservation_api.dart) aus. Im Serverbetrieb spricht `ServerpodReservations` per HTTP mit dem Backend. Im Rundgang antwortet `TourReservations` direkt auf dem Gerät.

![ReservationSync nutzt für Präsentation und Server dieselbe Schnittstelle.](docs/uml/reservation-api-de.svg)

[Mermaid-Quelle](docs/uml/reservation-api-de.mmd)

Die gestrichelten Pfeile mit Dreieck kennzeichnen die Implementierungen des Interfaces. [`ReservationSync`](app/lib/data/reservation_sync.dart) hängt nur von diesem Vertrag ab. Der Dienst liest offene Anfragen aus `Practice` und trägt das Ergebnis über die Dart-Extension `ReservationStore` ein.

[Der Rundgang](app/lib/features/presentation/run.dart) bekommt einen eigenen Riverpod-Container.

```dart
ProviderContainer createTourDesk(TourReservations reservations) {
  return ProviderContainer(
    overrides: [
      sessionProvider.overrideWith(_TourSession.new),
      serverModeProvider.overrideWithValue(false),
      ticketApiProvider.overrideWithValue(null),
      reservationApiProvider.overrideWithValue(reservations),
    ],
  );
}
```

Der entscheidende Punkt ist der fehlende Elterncontainer. Im [normalen App-Start](app/lib/main.dart) ersetzt eine Konfiguration die [Datenbanken im Arbeitsspeicher](app/lib/data/practice.dart) durch lokale Dateien. Der Rundgang erbt diese Einstellung nicht. Seine Empfangsrolle steht beim ersten Lesen fest. Beim [Zurücksetzen](app/lib/features/presentation/screen.dart) wechselt der Widget-Schlüssel. Flutter entfernt den alten Zustand und `dispose()` gibt den Container samt Datenbanken frei.

<details>
<summary>Wie lässt sich genau ein Terminkonflikt reproduzieren?</summary>

[TourReservations.submit](app/lib/features/presentation/run.dart) erkennt zwei Zeitfenster. Beide liegen am Folgetag. Eine unerwartete Anfrage fällt als Fehler auf.

```dart
@override
Future<ReservationReply> submit(ReservationRequest request) async {
  if (request.site != 'center' || request.cancel) {
    throw StateError('Unerwartete Aktion im Rundgang');
  }
  _taken.add(request.slot);
  if (request.slot == slotKey(first)) return ReservationReply.conflict;
  if (request.slot == slotKey(replacement)) return ReservationReply.confirmed;
  throw StateError('Unbekannte Zeit im Rundgang');
}
```

Die erste Anfrage meldet eine belegte Uhrzeit, die zweite eine Zusage. So lässt sich der Ablauf auch ohne Netz vorführen. Ob zwei echte Clients gleichzeitig denselben Termin bekommen können, prüft separat der [Paralleltest gegen PostgreSQL](backend/tool/check_reservations.sh).

</details>

#### Ein Termin mit zwei Anfrage-IDs

Bei einem Timeout bleibt A erhalten. Erst der Wechsel auf eine Ersatzzeit erzeugt B. [Prüffälle B-02 und B-03](#qualitätssicherung-der-terminvergabe)

**A und B sind unterschiedliche Anfragen für dieselbe lokale Zeile.** Die [Terminansicht](app/lib/features/presentation/cases.dart) übergibt das Profil beim ersten Speichern. Bei der zweiten Anfrage wählt sie nur noch den vorhandenen Eintrag und die Ersatzzeit. Das Diagramm lässt die Aktualisierungen der Widgets aus.

![Die erste Anfrage scheitert um 09:00 Uhr. Eine zweite Anfrage bestätigt 09:30 Uhr.](docs/uml/booking-de.svg)

[Mermaid-Quelle](docs/uml/booking-de.mmd)

Der [Workspace-Controller](app/lib/data/workspace.dart) erneuert nach Änderungen die beobachteten Kalenderdaten und startet den Abgleich. Bei Änderungen an der lokalen Warteliste wird auch deren Provider invalidiert.

```dart
void _refreshBookings({bool refreshWaitlist = false}) {
  if (!ref.mounted) return;
  ref.invalidate(appointmentsProvider);
  ref.invalidate(dayAvailabilityProvider);
  if (refreshWaitlist) ref.invalidate(appointmentWaitlistProvider);
  ref.read(reservationSyncProvider.notifier).changed();
}
```

Riverpod lädt beobachtete Daten neu. `changed()` plant den Abgleich ein. Ist der Dienst schon beschäftigt, merkt er sich einen weiteren Durchlauf.

[Das SQL für die Ersatzzeit](app/lib/data/reservation_store.dart) zeigt, welche Felder sich beim zweiten Versuch ändern.

```sql
UPDATE appointments SET start=?, booking_state='pending',
  request_id=lower(hex(randomblob(16))), requested_slot=?
WHERE id=? AND booking_state=? AND start=?
  AND NOT EXISTS(
    SELECT 1 FROM appointments
    WHERE start < ? AND start + duration_minutes * 60000 > ?
      AND id<>?$resourceFilter
  )
```

`id`, `title` und `patient_id` bleiben erhalten. Für die Ersatzzeit generiert SQLite eine neue Anfrage-ID aus 16 Zufallsbytes. Der Vergleich mit bisheriger Uhrzeit und Status verhindert, dass eine veraltete Ansicht einen inzwischen geänderten Termin verschiebt. `NOT EXISTS` prüft die Belegung auf diesem Gerät. Die Entscheidung zwischen zwei Geräten fällt am [eindeutigen Index auf dem Server](backend/db/002-reservations.sql).

#### Absage und verspätete Zusage

<details>
<summary>Diagramm und Code anzeigen</summary>

Im Serverbetrieb bleibt der Platz während `cancelling` lokal belegt. Die Startpfeile stehen für das Anlegen, die Endpunkte für das Entfernen der Zeile. Für `local`, `conflict` und `expired` genügt lokales Löschen.

![Eine späte Zusage hebt eine laufende Absage nicht auf.](docs/uml/reservation-states-de.svg)

[Mermaid-Quelle](docs/uml/reservation-states-de.mmd)

Die Antwort auf den Buchungsversuch kann erst nach dem Tipp auf **Absagen** eintreffen. [`applyReservation`](app/lib/data/reservation_store.dart) prüft deshalb die Anfrage-ID und den aktuellen Status direkt beim Schreiben.

```dart
if (request.cancel) {
  if (reply != ReservationReply.cancelled) throw const FormatException();
  await customStatement(
    "DELETE FROM appointments WHERE request_id=? AND booking_state='cancelling'",
    [request.id],
  );
} else {
  final status = switch (reply) {
    ReservationReply.confirmed => BookingStatus.confirmed,
    ReservationReply.expired => BookingStatus.expired,
    ReservationReply.conflict ||
    ReservationReply.cancelled => BookingStatus.conflict,
  };
  await customStatement(
    "UPDATE appointments SET booking_state=? WHERE request_id=? AND booking_state='pending'",
    [status.name, request.id],
  );
}
await recordSuccessfulSync('reservations', DateTime.now());
```

Eine verspätete Zusage für A findet nach dem Wechsel zu B keine passende ID. Hat der Empfang A bereits abgesagt, findet das Update zwar die ID, aber keine Zeile mehr im Zustand `pending`. Erst eine bestätigte Absage entfernt den Eintrag. Der [Reservierungstest](app/test/reservations_test.dart) öffnet die Datenbank erneut und spielt diese Reihenfolge nach.

</details>

#### Rückgängig während des Uploads

<details>
<summary>Diagramm und Code anzeigen</summary>

Beim Serverabgleich ist A12 gerade als **aufgerufen** unterwegs, als der Empfang den Aufruf zurücknimmt. Die Bestätigung gilt noch dem ersten Tipp. Der [QueueController](app/lib/features/waiting_room/queue.dart) hält dafür die Ticketnummer und den vorigen Status als Dart-Record fest.

```dart
Future<void> undo() async {
  final previous = _previous;
  if (previous != null) await _write(previous.$1, previous.$2, null);
}
```

`previous.$1` ist die Nummer, `previous.$2` der vorherige Status. Beide gehen durch denselben Schreibweg wie der erste Aufruf. Mit `null` verbraucht die Aktion den gespeicherten Schritt. Im Diagramm steht v0 für die Version vor dem ersten Upload.

![Die lokale Rücknahme bleibt erhalten, bis der Server den Status wartend in Version 2 bestätigt.](docs/uml/undo-de.svg)

[Mermaid-Quelle](docs/uml/undo-de.mmd)

[`QueueSync`](app/lib/features/waiting_room/sync.dart) übergibt die gesendete Fassung zusammen mit der Antwort an [`mergeTickets`](app/lib/data/ticket_store.dart). Wenn der Server genau den gesendeten Zustand bestätigt und lokal inzwischen ein anderer steht, greift dieser Zweig.

```dart
// A newer local edit (including undo) still needs its own upload.
await _saveTicket((
  code: local.code,
  stage: local.stage,
  version: remote.version,
), pending: true);
```

Der lokale Zustand bleibt `waiting`. Die Versionsnummer steigt auf 1. Mit `pending: true` wird die Korrektur beim nächsten Abgleich gesendet. Würde der Code die Antwort unverändert übernehmen, wäre A12 wieder aufgerufen. Der [Test zum Rückgängigmachen](app/test/queue_sync_test.dart) deckt auch den Verlust einer Bestätigung ab.

</details>

#### Antwort nach einem Standortwechsel

<details>
<summary>Diagramm und Code anzeigen</summary>

Eine Mitarbeiterin fragt in Mitte nach der Postabholung und wechselt während der Suche nach Nord. Auf dem Server darf die Sitzung weiterhin gültig sein. Trotzdem gehört die Antwort aus Mitte nicht in die Ansicht von Nord. Das folgende Diagramm zeigt die [Server-Demo](#praxisassistent-mit-quellen). [`AskHandbook`](app/lib/data/assistant_api.dart) ist der Funktionstyp des Flutter-Aufrufs.

![Die App verwirft Antworten bei geänderter Sitzung und zeigt nur die Antwort zur aktuellen Anfrage.](docs/uml/assistant-de.svg)

[Mermaid-Quelle](docs/uml/assistant-de.mmd)

Nach dem Aufruf von `PracticeAssistant.ask` prüft die [Serverroute](backend/bin/assistant_route.dart) die Sitzung erneut. Die Parameter stammen aus der ursprünglichen Kontoabfrage.

```sql
SELECT 1 FROM demo_sessions s JOIN demo_accounts a USING(username)
WHERE s.session_id=CAST(@id AS uuid) AND s.expires_at > now()
  AND a.active AND a.role=@role AND coalesce(a.site, 'both')=@scope
```

Eine abgelaufene oder gelöschte Sitzung, ein Rollenwechsel oder eine geänderte Standortfreigabe ergeben keinen Treffer. Die Route antwortet dann mit HTTP 401. Auch eine erfolgreiche Antwort passiert in Flutter noch die Prüfung des [AssistantController](app/lib/features/assistant/controller.dart).

```dart
if (!ref.mounted ||
    run != _generation ||
    !session.canAsk ||
    !identical(session, ref.read(sessionProvider))) {
  return;
}
state = [...history, (question: question, busy: false, reply: reply)];
```

`ref.mounted` prüft die Lebensdauer des Providers. Die Laufnummer verwirft Antworten nach dem Leeren des Verlaufs. `canAsk` berücksichtigt den Ablauf der Freigabe. `identical` verlangt genau das ursprüngliche Sitzungsobjekt. Selbst ein Wechsel von Mitte nach Nord und zurück erzeugt neue Objekte. Der [Test mit verzögerter Antwort](app/test/assistant_test.dart) prüft Standortwechsel, Leeren und Doppeltippen.

</details>

### Branch-Verlauf des Projekts

[Scrollansicht herunterladen](docs/branches.html?raw=true) · [SVG öffnen](docs/git-tree.svg) · [Aktuelle Branches](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/branches)

Öffne die heruntergeladene HTML-Datei im Browser, um den Verlauf in einem eigenen Fensterbereich vertikal zu scrollen. Auf GitHub kannst du die Grafik direkt aufklappen.

<details>
<summary>Alle 39 Branches anzeigen · Stand nach PR #47</summary>

![Branch-Verlauf von MediFlow mit main und 38 weiteren Branches. Die Linien verbinden jeden Quellbranch mit seinem Zielbranch.](docs/git-tree.svg)

Die zuletzt geöffneten Pull Requests stehen oben. Die Linien zeigen die Zielbranches der ersten 47 Pull Requests. Direkt aufeinanderfolgende PRs desselben Branches sind zusammengefasst. Die Abstände sind nicht maßstabsgetreu.

</details>

### Projektverlauf im Gantt-Diagramm

Am **12. und 13. Dezember 2026** entstand aus der lokalen Warteliste eine Flutter-Demo mit Serverabgleich, Praxisassistent und Schichtübergabe. Die neun Balken gruppieren die [ersten 44 Pull Requests](https://github.com/jonasermert/medi-center-arbeitsprobe/pulls?q=is%3Apr+is%3Amerged+sort%3Acreated-asc). Jeder Balken reicht vom Öffnen des ersten PRs der Gruppe bis zum letzten Merge. Die Zeitachse zeigt Berliner Ortszeit (MEZ) einschließlich Wartezeiten und Pausen. Die aktive Entwicklungszeit lässt sich daraus nicht ablesen.

![Gantt-Diagramm für PR 1–44. Die Kalendererweiterungen und die Prüfung der Praxiszeit liefen parallel. Am zweiten Tag folgten Android, Pakete und Dokumentation.](docs/uml/timeline-de.svg)

[Mermaid-Quelle](docs/uml/timeline-de.mmd) · [Zeitmessung bis PR 7](benchmarks/HISTORY.md) · [Sitzungsprotokolle](session-logs/)

**Warum überlappen sich die Balken?** Während [PR 15](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/15) die Buchungsregeln prüfte, kamen unter anderem [flexible Termindauern](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/22) und [Terminserien](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/23) hinzu. Die [gemeinsame Prüfung](session-logs/2026-12-12-25.md) musste deshalb auch klären, wie die neuen Kalenderfunktionen mit der Praxiszeit zusammenspielen.

### T3 Code

In [T3 Code](https://app.t3.codes/) den gesamten Repository-Ordner öffnen. In **Settings → Projects → Actions** die sieben Aktionen aus [t3.json](t3.json) prüfen und importieren. Neue Threads verwenden standardmäßig einen eigenen Git-Worktree. Lokale Einstellungen können das überschreiben. Alle Aktionen starten manuell. Pro Worktree die benötigten Abhängigkeiten vorbereiten.

1. **Flutter vorbereiten** lädt die Abhängigkeiten in `app/`. Für denselben Prüfstand wie die CI Flutter 3.50.3 verwenden.
2. **Format und Analyse**, **Buchung und Empfang** und **Flutter mit Coverage** prüfen den Code. **README prüfen** gleicht die Beispiele ab.
3. **Serverantworten offline** benötigt Bash und jq. Diese Gegenprobe ersetzt keinen echten [Serverlauf](.github/workflows/backend.yml).
4. **MediFlow starten** nutzt das ausgewählte Flutter-Gerät. Nur mit synthetischen Beispielen arbeiten.

Für die Web-App den eigenen Rechner über `t3 connect` verbinden. Laufende Agenten vor einem möglichen Dienstneustart abschließen. Nur eigene Geräte bestätigen. Die Konfiguration enthält weder Tokens noch automatische Freigaben. [Dokumentation](https://t3.codes/docs/t3-json)

### Qualitätssicherung der Terminvergabe

Der Empfang darf eine Vormerkung erst nach der passenden Serverantwort als bestätigt behandeln. Vor dem Coding halten wir Ausgangslage, erwartetes Ergebnis und einen Gegenfall im [Issue](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/issues/53) fest. Jede Zeile benennt eine eigene Fehlerquelle.

| Fall | Erwartung | Nachweis |
|---|---|---|
| B-01 · zwei Plätze am Empfang | Zwei IDs konkurrieren am selben Standort um dieselbe Zeit. Genau einmal 200 und einmal 409, danach genau eine Belegung. Ein anderer Standort bleibt unabhängig. | [Parallele HTTP-Aufrufe](backend/tool/check_reservations.sh) und [Konfliktmeldung im Widget](app/test/presentation_test.dart) |
| B-02 · Antwort verloren | Der Server speichert, die Antwort fehlt. Der Worker lässt den Termin offen, wiederholt dieselbe Anfrage und setzt die Wartezeit nach Erfolg zurück. Auch nach Öffnen der SQLite-Datei bleibt die ID erhalten. | [Worker und Drift](app/test/reservations_test.dart) sowie Belegung vor und nach dem Replay im Serverlauf |
| B-03 · Ersatzzeit | Nur B bestätigt die neue Zeit. Eine alte Antwort auf A ändert weder Zustand noch Person, Titel oder lokale Zeile. | [Drift und Widget](app/test/reservations_test.dart) |
| B-04 · verwechselte Bestätigung | Standort und Uhrzeit stimmen überein, aber die ID gehört zu einer anderen Anfrage. Die Vormerkung bleibt offen, bis die ursprüngliche ID bestätigt wird. | [210 Varianten](tool/check_booking_reply.dart) und [Wiederholung mit Drift](app/test/reservations_test.dart) |
| W-01 · Warteliste | Eine Millisekunde vor der 24-Stunden-Grenze bleibt das Angebot aktiv. Genau an der Grenze rückt die nächste passende Person nach, sofern der Termin noch bevorsteht. | [Grenztest](app/test/reservations_test.dart) |
| W-02 · Annahme | 24 Stunden oder früherer Terminbeginn. Nur vor der Grenze ist eine einmalige Annahme möglich. Beim Terminbeginn gibt es kein Folgeangebot. | [Sechs Fälle mit Drift](app/test/waitlist_deadline_test.dart) · [Gegenprobe](tool/check_waitlist_mutation.sh) |

#### Prüfungen wiederholen

**Gegenprobe W-02.** Nach der Paketauflösung im Projektstamm `bash tool/check_waitlist_mutation.sh` ausführen. Die sechs Fälle prüfen die Annahme jeweils eine Millisekunde vor der Frist, genau an der Grenze und eine Millisekunde danach. Eine erneute Annahme darf keinen zweiten Termin anlegen. Die Gegenprobe setzt in einer temporären Kopie die Frist absichtlich auf 24 Stunden, auch wenn der Termin früher beginnt. Nur die erwartete Abweichung der gespeicherten Frist zählt als erkannter Fehler. Ein Buildfehler oder eine unerwartet erfolgreiche Gegenprobe stoppt die Prüfung. [Prüfprotokoll](session-logs/2026-12-22-waitlist.md)


Im Projektstamm mit Bash und jq starten. Der erste Befehl prüft die Antwortauswertung offline. Er verwirft falschen HTTP-Code, Zustand, Standort, Uhrzeit und ein zusätzliches Feld sowie eine fehlende oder vertauschte ID.

**B-04** · `dart tool/check_booking_reply.dart` prüft den Antwortvertrag offline. Zuerst den Server aktualisieren, dann die App. Nur die Antwort auf den Buchungs- oder Stornoauftrag enthält die gespeicherte ID. Die Belegungsliste bleibt ohne IDs. Bei fehlender ID den Rollout stoppen und den Serverstand prüfen. [Protokoll und Rückfallweg](session-logs/2026-12-22-booking-id.md).

```bash
bash backend/tool/test_reservation_result.sh
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test test/reservations_test.dart test/presentation_test.dart
flutter test --coverage
```

Der [Flutter-Workflow](.github/workflows/flutter.yml) prüft das Format und führt die fokussierten Fälle vor der Gesamtsuite aus. Die [Server-Demo](.github/workflows/backend.yml) nutzt eine separate Datenbank. Lokal nur in einer frischen, isolierten [Demo](backend/README.md) mit synthetischen Daten aus dem Projektstamm `bash backend/tool/check_reservations.sh` starten. Ein grüner Ersatzdienst belegt keine konkurrierenden PostgreSQL-Schreibzugriffe.

**Abnahme und Stopp.** Zwei Geräte auf denselben freien Platz ansetzen, beide Kalender neu laden und die Konfliktauflösung bei großer Schrift prüfen. Im PR Commit, SDK, Gerät, Soll/Ist und Link zum Lauf festhalten. Bei Doppelzusage, falschem Standort oder fehlendem Beleg zur geänderten Regel die Freigabe zurückstellen. Bei einem Vorfall die betroffene Vergabe pausieren, gespeicherte Buchungen abgleichen und die letzte geprüfte Version wiederherstellen. Konfliktquote und echte Doppelzusagen getrennt beobachten. Den Fehler mit einem Regressionstest und [Session-Log](session-logs/2026-12-22-qa.md) abschließen.

Die folgenden Testzahlen sind historische Momentaufnahmen. [Sitzung 49](session-logs/2026-12-22-49.md) vermerkt in einer separaten Arbeitskopie 102 erfolgreiche und 11 fehlgeschlagene Tests. Für eine Entscheidung zählt der Lauf zum aktuellen Prüfstand.

### Testfälle und Ergebnisse

**Testlauf vom 13. Dezember 2026** · [Stand nach PR 44](https://github.com/jonasermert/medi-center-arbeitsprobe/commit/0df1aefffc416fc190998224081d421f40d76715) · Flutter 3.50.2 unter Linux · **107 von 107 automatisierten Tests bestanden**. Die Tabellen zeigen ausgewählte Prüfpunkte. Ein Widget-Test kann mehrere davon abdecken. Die drei manuellen Prüfungen zählen separat.

**Bestanden** bedeutet, dass die Beobachtung der Erwartung entspricht. **Fehlgeschlagen** bedeutet, dass sie davon abweicht. Ein erwarteter Buchungskonflikt ist deshalb ein erfolgreicher Testfall.

#### Unit-Tests

| Test-ID | Vorbedingung und Aktion | Erwartetes Ergebnis | Tatsächliches Ergebnis | Status |
|---|---|---|---|---|
| [UT-01](app/test/booking_time_test.dart) | 29.03.2026 in Berlin. Tagesgrenzen und halbstündige Termine berechnen. | Der kurze Tag behält alle 20 Startzeiten. | 23 Stunden, 20 eindeutige Zeiten von 08:00 bis 17:30 Uhr. | Bestanden |
| [UT-02](app/test/booking_time_test.dart) | 25.10.2026 in Berlin. Dieselbe Berechnung beim Wechsel zur Winterzeit ausführen. | Die doppelte Stunde erzeugt keinen weiteren Termin. | 25 Stunden, dieselben 20 eindeutigen Zeiten. | Bestanden |
| [UT-03](app/test/sync_retry_test.dart) | Zwei getrennte Abgleiche starten und nur die Warteliste zurücksetzen. | Höchstens 60 Sekunden Pause. Die Buchungen behalten ihren eigenen Zähler. | Warteliste 2, 4, 8, 16, 32, 60, 60, 60 Sekunden, nach Reset 2. Buchungen 2 und 4 Sekunden. | Bestanden |

Im [Zeitzonentest](app/test/booking_time_test.dart) liegen die Zeitumstellungen vor der Öffnung. Der Abstand zwischen zwei lokalen Mitternächten variiert. Für den Empfang bleiben die Öffnungszeiten gleich.

```dart
final from = PracticeTime.midnight(opening.toLocal());
final until = PracticeTime.midnight(opening.toLocal(), offset: 1);
expect(from.isAtSameMomentAs(start), isTrue);
expect(until.isAtSameMomentAs(end), isTrue);
expect(until.difference(from).inHours, change.hours);

final slots = appointmentSchedule.slots(opening.toLocal()).toList();
expect(slots, hasLength(20));
expect(slots.map(slotKey).toSet(), hasLength(20));
```

`hasLength(20)` allein würde auch eine Liste mit einer doppelten und einer fehlenden Uhrzeit akzeptieren. `toSet()` entfernt doppelte Schlüssel. Der zweite Vergleich deckt diesen Fehler auf.

![UML-Sequenz für UT-01 und UT-02. Der Test vergleicht die Tagesgrenzen und prüft anschließend Anzahl und Eindeutigkeit der Termine.](docs/uml/test-time-de.svg)

[Mermaid-Quelle](docs/uml/test-time-de.mmd) · [Berechnung der Praxiszeit](app/lib/domain/booking_schedule.dart)

#### UI-Tests mit Flutter

Die [Widget-Tests](app/test/presentation_test.dart) bedienen den Rundgang bei 360 × 760 logischen Pixeln. [TourReservations](app/lib/features/presentation/run.dart) liefert die beiden Antworten lokal. Die App verwendet dabei ihren regulären Buchungsablauf mit Drift. Den Wettbewerb zweier Anfragen um denselben Platz prüft der [separate Servertest](backend/tool/check_reservations.sh).

| Test-ID | Vorbedingung und Aktion | Erwartetes Ergebnis | Tatsächliches Ergebnis | Status |
|---|---|---|---|---|
| UI-01 | Station 1. A12 aufrufen und den Aufruf zurücknehmen. | Beide Zähler wechseln und kehren zum Ausgangswert zurück. | Wartend / aufgerufen wechselte von 2 / 1 auf 1 / 2 und zurück auf 2 / 1. | Bestanden |
| UI-02 | Station 2. 09:00 vormerken, danach 09:30 anfragen. | Erst Konflikt, dann Bestätigung mit demselben Profil. | „Zeit bereits belegt“, danach „Bestätigt“ und „Profil #1“ jeweils einmal gefunden. | Bestanden |
| UI-03 | Konflikt offen. Reset abbrechen, dann bestätigen und Station 2 erneut öffnen. | Abbrechen erhält den Konflikt. Zurücksetzen leert nur den Rundgang. | Erst „Zeit bereits belegt“, danach „Noch keine Vormerkung“. A12 und das bestehende Demoprofil außerhalb des Rundgangs blieben erhalten. | Bestanden |

Der [Test für UI-02](app/test/presentation_test.dart) prüft die sichtbaren Texte nach jedem Tippen. `findsOneWidget` schlägt sowohl bei einem fehlenden als auch bei einem doppelten Treffer fehl.

```dart
await _press(tester, '09:00 vormerken');
expect(find.text('Zeit bereits belegt'), findsOneWidget);
await _press(tester, '09:30 anfragen');
expect(find.text('Bestätigt'), findsOneWidget);
expect(find.textContaining('Profil #1'), findsOneWidget);
```

![UML-Sequenz für UI-02. Der WidgetTester prüft die Konfliktmeldung für Anfrage A und die Bestätigung mit Profil für Anfrage B.](docs/uml/test-tour-de.svg)

[Mermaid-Quelle](docs/uml/test-tour-de.mmd) · [Buchungslogik im Detail](#ein-termin-mit-zwei-anfrage-ids)

#### Manuelle Tests

Für die Sichtprüfung wurde der Flutter-Rundgang im Widget-Testfenster schrittweise per Koordinaten bedient. Die verlinkten Aufnahmen zeigen jeweils 360 × 760 logische Pixel. Zum Nachspielen **Präsentation starten** und über **Station wählen** zur angegebenen Station wechseln. Alle Daten sind fiktiv.

| Test-ID | Vorbedingung und Aktion | Erwartetes Ergebnis | Tatsächliches Ergebnis | Status |
|---|---|---|---|---|
| MA-01 | Station 1. A12 aufrufen und zurücknehmen. | Status und Beschriftung der Aktion passen zusammen. | [Aufgerufen mit „Aufruf zurücknehmen“](docs/screenshots/queue-called.png), danach [Wartet mit „A12 aufrufen“](docs/screenshots/queue-undo.png). | Bestanden |
| MA-02 | Station 2. Für Mira Demo erst 09:00, dann 09:30 wählen. | Der Konflikt bietet eine Ersatzzeit an. Die Bestätigung nennt das Profil. | [Konflikt und Aktion für 09:30](docs/screenshots/booking-conflict.png) sichtbar, danach [Bestätigung mit Profil #1](docs/screenshots/booking-confirmed.png). | Bestanden |
| MA-03 | Station 4. Quelle in Mitte öffnen, zu Nord wechseln und die neue Quelle öffnen. | Abholzeit, Annahmeschluss und Ablage wechseln gemeinsam. | [M-02](docs/screenshots/handbook-mitte.png) zeigt 13:30 / 13:15 Uhr und die blaue Ablage. [N-02](docs/screenshots/handbook-nord.png) zeigt 14:30 / 14:15 Uhr und die grüne Ablage. | Bestanden |

Das [Handbuchbeispiel](app/lib/features/presentation/evidence.dart) lädt vorbereitete Auszüge. Bei einem Standortwechsel erhält die Quellenkarte mit `ValueKey(example.id)` eine neue Identität. So bleibt die zuvor aufgeklappte Quelle nicht unter dem neuen Standort offen. Prüfungen auf echten Geräten mit [VoiceOver und TalkBack](docs/calendar-accessibility.md) stehen separat aus.

#### Tests lokal wiederholen

Im Ordner `app/` führt der erste Testbefehl die drei verlinkten Dateien aus. Der letzte startet die gesamte Testsuite einschließlich der übrigen Widget-Tests.

```sh
flutter pub get
flutter test test/booking_time_test.dart test/sync_retry_test.dart test/presentation_test.dart
flutter test
```

### Tests und Messwerte

Die Flutter-CI veröffentlicht nach `flutter test --coverage` die Zeilenabdeckung im Jobbericht und `lcov.info` als Artefakt. Nach erfolgreicher Prüfung laufen Gerätesimulation, Builds und die [Zeitzonenmatrix](docs/booking-time.md). Die [Kalenderbedienung](docs/calendar-accessibility.md) und die [Handbuchfreigabe](backend/editorial/README.md) haben eigene Prüfschritte. Das Wartezimmer und die Reservierungen wiederholen fehlgeschlagene Abgleiche nach 2 bis maximal 60 Sekunden. Erfolg oder Sitzungswechsel setzen die Wartezeit zurück.

Die [Präsentationstests](app/test/presentation_test.dart) durchlaufen alle fünf Stationen, vergleichen die Auszüge mit dem Handbuch und kontrollieren, dass der Reset die vorhandene Demo unverändert lässt. Der [Integrationstest](app/integration_test/reception_test.dart) wiederholt die Umbuchung und den Neustart in der Flutter-Engine. Ein [eigener Workflow](.github/workflows/diagrams.yml) prüft die [Mermaid-Quellen](docs/uml/) und die zugehörigen SVG-Dateien.

| Frage | Ergebnis oder Prüfmöglichkeit |
|---|---|
| Wie lange dauerte die Umsetzung? | [1 h 11 min 39 s bis zum Merge von PR 7](benchmarks/HISTORY.md), einschließlich CI und Wartezeiten. Die aktive Arbeitszeit ist unbekannt. |
| Wie wurde die Teamfunktion bewertet? | [Eigene Aufgabe nach dem Vorbild von Flutter Bench](benchmarks/TASK.md). Vier Funktionsprüfungen und zwei Qualitätsprüfungen. Der [Vergleich in PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/8) zeigt die Auswirkungen einer Formatkorrektur. |
| Wie läuft die App mit 1.000 Profilen? | [MediFlow Bench](benchmarks/README.md) misst Datenbankoperationen und Scrollen getrennt. Der [Scrollvergleich](session-logs/2026-12-12-06.md#erster-scrollvergleich) zeigt die Werte vor und nach dem Umbau der Kartei. [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml) stellt Messdaten zum Download bereit. |

Die [Zugriffstests](backend/tool/check_access.sh) prüfen fehlende und abgelaufene Sitzungen, das Abmelden und gesperrte Standorte gegen den laufenden Server. Die [Flutter-Integration](app/tool/server_access_test.dart) prüft den Zugang von Empfang und Gast.

Der [Flutter-Workflow](.github/workflows/flutter.yml) prüft den Code, baut Android und iOS und führt den Empfangsablauf unter Linux aus. Mit einem verbundenen Gerät startest du im Ordner `app/` den Test über `flutter test integration_test/reception_test.dart`. Er verwendet eine eigene Datenbank im Arbeitsspeicher. Für Benachrichtigungen und Scrollverhalten steht der Vergleich mit echten Geräten aus.

### Architektur und Planung

Ab 720 logischen Pixeln Fensterbreite wechselt die Navigation an den linken Rand. Die Kartei entscheidet anhand ihres **verfügbaren Platzes**. Ab 640 logischen Pixeln neben der Navigation kann sie Liste und Profil gleichzeitig zeigen.

Der [Navigationsfluss](#navigationsfluss-screenflow) zeigt die Wege durch Anmeldung, Check-in und Schichtübergabe.

**Datenfluss.** Die App schreibt über Drift in die lokale Datei des ausgewählten Standorts. Die Server-Demo ergänzt den Abgleich von Tickets und Reservierungen sowie den Zugriff auf das Praxishandbuch. Gestrichelte Verbindungen zeigen geplante Erweiterungen.

![Riverpod verbindet die Oberfläche mit Drift und den Serverdiensten.](docs/uml/data-flow-de.svg)

[Mermaid-Quelle](docs/uml/data-flow-de.mmd)

<details>
<summary>Offline-Synchronisierung im Wartezimmer</summary>

Für jedes Ticket zählt der zuletzt lokal gespeicherte Status. Der Empfang kann bei abweichenden Versionen den lokalen oder den entfernten Stand wählen.

![Der Ticketabgleich erkennt Versionskonflikte und bietet die Auswahl des gültigen Stands an.](docs/uml/queue-sync-de.svg)

[Mermaid-Quelle](docs/uml/queue-sync-de.mmd)

</details>

<details>
<summary>Terminreservierung und Konflikte</summary>

![Der Empfang kann eine belegte Zeit ändern oder die Vormerkung verwerfen.](docs/uml/slot-conflict-de.svg)

[Mermaid-Quelle](docs/uml/slot-conflict-de.mmd)

</details>

<details>
<summary>Praxisassistent und Quellenprüfung</summary>

![Rolle, Standort und Belege bestimmen, welche Antwort der Assistent zeigen darf.](docs/uml/evidence-de.svg)

[Mermaid-Quelle](docs/uml/evidence-de.mmd)

</details>

### Agenten und Dokumentation

[KI-Arbeitsablauf](docs/ai-workflow.md) · [Glossar](docs/glossary.md) · [Prüfungen nach Änderungsbereich](docs/testing.md)

**Zusammenarbeit mit KI.** Jonas Ermert legt die Anforderungen fest und entscheidet über die Freigabe. [OpenAI Codex](https://github.com/codex) hat an Code, Tests und Dokumentation mitgearbeitet. Ein Beispiel ist die [Prüfung der Anfrage-ID bei Buchung und Stornierung](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/pull/62).

Die [Session-Logs](session-logs/) dokumentieren Aufträge, Entscheidungen und offene Prüfungen als bereinigte Zusammenfassungen. [Sitzung 25](session-logs/2026-12-12-25.md) beschreibt die Integration der Terminregeln nach PR #28. [Sitzung 11](session-logs/2026-12-12-11.md) beschreibt den Präsentationsmodus und die Prüfung der UML-Diagramme. [Sitzung 10](session-logs/2026-12-12-10.md) zeigt den automatisierten Test mit lokalem Sprachmodell und die Prüfung der Quellen. [Sitzung 09](session-logs/2026-12-12-09.md) dokumentiert die Anmeldung, die Zugriffsprüfung und den Abgleich der Codeausschnitte. [Sitzung 07](session-logs/2026-12-12-07.md) beschreibt den Offline-Abgleich der Tickets. [Sitzung 08](session-logs/2026-12-12-08.md) zeigt, wie die konkurrierenden Buchungen getestet wurden. Ein Beispiel für parallele Arbeit ist [Sitzung 04](session-logs/2026-12-12-04.md) mit einem koordinierenden Agenten und fünf spezialisierten Agenten. Die ursprüngliche Planung beschreibt 25 mögliche Rollen. Die tatsächliche Besetzung steht im jeweiligen Protokoll.

<details>
<summary>Ursprünglicher Plan · 25 Rollen und gemeinsame Prüfung</summary>

![Ursprünglicher Plan für 25 Rollen mit gemeinsamer Prüfung und Merge durch Jonas.](docs/uml/roles-de.svg)

[Mermaid-Quelle](docs/uml/roles-de.mmd)

</details>

[Architekturdokumentation](docs/architecture.md) · [Arbeitsregeln](AGENTS.md) · [Rollen](agents/) · [Quellcode](app/lib/)

Für den Projektcode wurde keine Weiterverbreitungslizenz erteilt. Das App-Icon basiert auf [Lucide Heart Pulse](https://lucide.dev/icons/heart-pulse). Die [Icon-Lizenz](app/assets/LICENSE-lucide.txt) liegt bei.

[Zum Inhaltsverzeichnis](#inhaltsverzeichnis) · [English](#english)

---

## English

**[T3 Code](#t3-code)** · Open the repository root and import [t3.json](t3.json) under Settings → Projects → Actions. Run setup in each new worktree. The seven actions are manual and target macOS or Linux.

**MediFlow is my Flutter work sample for Medic-Center Nürnberg.** Two reception desks try to book the same slot. While one is offline, the other secures the last opening. MediFlow saves both requests, shows the conflict after sync and offers a replacement time. Each device keeps the booking title and profile locally.

**To try it**, open the [local Flutter app](#getting-started) and select **Präsentation starten → Station wählen → Termin**. The tour simulates server responses. Without installing the app, you can compare the [09:00 conflict](docs/screenshots/booking-conflict.png) with the [09:30 confirmation](docs/screenshots/booking-confirmed.png).

For a test on two devices, follow the [appointment demo](backend/README.md#appointment-demo). The [server demo](#sign-in-and-roles) adds sign-in, site permissions and synchronization through Serverpod and PostgreSQL. The [practice assistant](#practice-assistant-with-sources) answers questions using the selected site’s fictional handbook. The [code excerpts](#key-code-excerpts) show how Flutter, Riverpod and Drift work together.

This independent application project does not describe verified internal procedures at Medic-Center. **Use fictional data only.** SQLite files are unencrypted. The local demo lets you choose a role freely. The app is unsuitable for clinical use. The walkthrough keeps the German labels shown in the app.

### Tech stack overview

**What happens when reception requests a slot while offline?** Flutter shows a pending booking, Riverpod updates the view and Drift stores the request in SQLite. Once the server demo reconnects, it sends the request to Serverpod. PostgreSQL allows only one `confirmed` request for a given site and slot. The [booking sequence](#one-appointment-with-two-request-ids) shows how the app handles a conflict.

![MediFlow word cloud with Flutter and Dart at the centre, surrounded by Riverpod, Drift, SQLite, Serverpod, PostgreSQL, Docker Compose and project tools.](docs/tech-stack.svg)

Blue represents the mobile app, teal represents storage and services, and orange represents build, testing and documentation tools. Larger words highlight the core technologies. Font size does not measure code volume.

| Area | Technologies | Example in the project |
|---|---|---|
| Interface | Flutter, Dart, Material 3, Jonas Theme | The [app](app/lib/main.dart) applies colours and typography in light and dark mode. |
| State and navigation | Riverpod, go_router | [Providers](app/lib/data/workspace.dart) supply data for the selected site. The [router](app/lib/app/shell.dart) connects the five main destinations. |
| Local storage and time | Drift, SQLite, timezone, clock | [Practice](app/lib/data/practice.dart) manages each site's database files. [PracticeTime](app/lib/domain/booking_schedule.dart) calculates slots in Berlin time. |
| Native features | Kotlin on Android, Swift on iOS | A [Flutter channel](app/lib/features/reminders.dart) passes reminders to [Android](app/android/app/src/main/kotlin/dev/ermert/mediflow/MainActivity.kt) and [iOS](app/ios/Runner/AppDelegate.swift). |
| Server and database | Serverpod, PostgreSQL | The [reservation handler](backend/bin/reservations_route.dart) and a [unique index](backend/db/002-reservations.sql) arbitrate concurrent bookings. |
| Practice assistant | Dart, optional Ollama with Qwen2.5 | [Handbook search](backend/bin/handbook.dart) returns sources even without a model. The [Ollama client](backend/bin/ollama.dart) receives only the question and relevant excerpts. |
| Build and runtime | Gradle, Docker Compose | [Gradle](app/android/app/build.gradle.kts) builds the Android app. [Compose](#docker-and-docker-compose) starts the local server services. |
| Quality and documentation | flutter_test, integration_test, GitHub Actions, Mermaid | [Widget tests](app/test/), [integration tests](app/integration_test/), [workflows](.github/workflows/) and [diagrams](docs/uml/) document and verify behaviour. |

The [app manifest](app/pubspec.yaml) and [server manifest](backend/pubspec.yaml) list dependencies. The [Flutter](app/pubspec.lock) and [server](backend/pubspec.lock) lockfiles record the resolved versions.

### FAQ (English)

<details>
<summary><strong>How can I try MediFlow in two minutes?</strong></summary>

Select **Präsentation starten → Station wählen → Termin**. Request 09:00, then try 09:30. You can see a booking conflict and its resolution without an account or server. The [guided tour](#presentation-mode) uses its own in-memory data.

</details>

<details>
<summary><strong>Can I enter real patient data?</strong></summary>

No. Use fictional information throughout, including tasks, questions and handover notes. The local SQLite files are unencrypted. MediFlow is a work sample built around fictional practice workflows.

</details>

<details>
<summary><strong>What happens if two reception desks book the same slot?</strong></summary>

In the server demo, only one request can secure the slot. **Vorgemerkt** means confirmation is pending. If you see **Zeit bereits belegt**, select **Neue Zeit wählen** to keep the profile and title. The [sequence diagram](#one-appointment-with-two-request-ids) shows why the second attempt gets a separate request ID.

</details>

<details>
<summary><strong>Why is a confirmed appointment missing or shown without a name?</strong></summary>

Open **Termine** (Appointments) in the server demo and check the site and date in `Europe/Berlin`. The device that made the booking displays the local appointment with its profile and title. Another device only sees that the slot is occupied after refreshing availability. Profiles and titles stay on the original device. The standalone demo uses its own data and does not show server bookings.

</details>

<details>
<summary><strong>Why is my check-in missing on another device?</strong></summary>

Check that both devices are signed in to the same site in the [server demo](#sign-in-and-roles). Open the dashboard or waiting room on both devices. The app waits eight seconds between sync cycles. Compare ticket numbers because the profile link stays on the original device.

</details>

<details>
<summary><strong>What can I do during a network outage?</strong></summary>

The standalone demo works offline. In the server demo, you can record changes locally until the session expires. Pending bookings and cancellations survive a restart. Sign back in with access to the relevant site and check the [sync status](#queue-synchronization).

</details>

<details>
<summary><strong>How does the next shift see my note?</strong></summary>

On the same device and at the same site, open **Übersicht → Schichtübergabe → Verlauf**. Expand the entry and acknowledge it. The [handover](#shift-handover) captures the state at the time you saved it. Outstanding tasks stay open.

</details>

<details>
<summary><strong>Does the practice assistant require a language model?</strong></summary>

No. Staff accounts can [search the approved handbook](#practice-assistant-with-sources). The optional local model selects sentences supported by the sources. If no passage matches your role, site and question, the app reports that result and skips the model call.

</details>

<details>
<summary><strong>How can I review the work done with AI agents?</strong></summary>

The [session logs](session-logs/) record tasks, decisions, tests and open questions. For example, [session 33](session-logs/2026-12-12-33.md) describes how two reception desks created and resolved a conflict. See [agents and documentation](#agents-and-documentation) for the original role assignments.

</details>

### Presentation mode

Select **Präsentation starten** on the sign-in screen. The tour works without an account, server or language model. **Station wählen** takes you straight to any of the five stops. For a quick introduction, try **Termin** alongside the [UML sequence diagram](#one-appointment-with-two-request-ids).

| Station | Try it | What to look for |
|---|---|---|
| Warteliste | Call A12 and undo the call | The waiting count drops from two to one and returns to two. |
| Termin | Tap **09:00 vormerken**, then **09:30 anfragen** | The simulated service reports the first slot as taken. The replacement stays linked to profile #1. |
| Team | Assign “Tagesplan prüfen” to Nora Demo and complete it | Both the assignment and status remain visible when you return. |
| Handbuch | Expand the source for Mitte and switch to Nord | Two prepared [handbook excerpts](backend/knowledge/handbook.json) show different collection times. This step makes no model call. |
| Messwerte | Expand the development history and database timings | The screen shows [elapsed time to PR 7](benchmarks/HISTORY.md), the [scroll comparison](session-logs/2026-12-12-06.md#erster-scrollvergleich) and [PR 13 measurements](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/runs/48969632385/job/150617245209). |

Confirm **Rundgang zurücksetzen** to start with fresh sample data. **Beenden** or closing the tour returns you to sign-in. The first three stations run the usual application logic with their own in-memory databases. The [standalone demo](#walkthrough) keeps its saved data.

### Walkthrough

Run the app without the server flag for this walkthrough. The built-in fixtures let you try a typical shift at reception.

1. **Start a shift.** Choose **Nürnberg Mitte** and **Empfang** (reception), then tap **Demo starten**. A fresh database has two waiting tickets, one called ticket and three profiles.
2. **Call a ticket.** Open **Zur Warteliste**, call A12 and mark it complete. Use **Rückgängig** to undo the last change. Restarting keeps ticket status and resets undo history.
3. **Find a profile.** Open **Patienten** and search for `Mira` or `#1`. IDs distinguish people with identical names. Select the profile and resize the window. The list and profile appear side by side when space allows. The selection and search text survive resizing.
4. **Book directly.** Tap **Termin planen** in the profile. Choose a day, a fictional title, a team member, a duration and an available start time. The saved booking appears in both the profile and the calendar. **Termine** also allows bookings without a linked profile. In the local demo choose 30 or 60 minutes, starting on a 30-minute grid between 08:00 and 18:00.
5. **Try reminders.** In **Termine**, find a booking more than 15 minutes away. Tap the bell to opt into a local reminder. The notification omits names and appointment titles. Android restores future reminders after a device restart and discards expired ones. The bell and menu show blocked permissions and known scheduling or delivery problems, refreshing when you return to the app. Android alarms may be delayed, and the app cannot reliably confirm that a notification was displayed. Cancelling a booking removes its scheduled reminder.
6. **Assign a task.** Open **Aufgaben → Team**, create a fictional team member and assign a task. The overview shows unassigned tasks, team progress and the next seven days of appointments.
7. **Check sites and roles.** Use the dashboard location icon to switch to **Nürnberg Nord**. Changes made in Mitte stay there. Sign out and choose **Gast** to check read-only access.

Use the person-plus icon to add a profile. Open a profile to edit or delete it. Removing a profile or team member leaves bookings or tasks unassigned. Clearing app storage deletes local changes, including any pending uploads.

### Wireframes and UI mockups

These nine mockups use the Flutter widgets from the standalone demo at 450 × 910 logical pixels. The blue palette highlights controls for this guide. The app keeps its original theme and German labels. Select any image for a larger view.

**1 · From sign-in to the waiting room**

<p align="center">
  <a href="docs/wireframes/start.webp"><img src="docs/wireframes/start.webp" width="31%" alt="Start screen with site selector, reception role and Demo starten"></a>
  <a href="docs/wireframes/dashboard.webp"><img src="docs/wireframes/dashboard.webp" width="31%" alt="Dashboard with two waiting tickets and Zur Warteliste"></a>
  <a href="docs/wireframes/queue.webp"><img src="docs/wireframes/queue.webp" width="31%" alt="Waiting room with Check-in and three sample tickets"></a>
</p>

Choose **Empfang** (reception) and tap **Demo starten**. On the dashboard, **Zur Warteliste** opens the waiting room. The three sample tickets are already there before the first check-in.

**2 · From arrival to handover**

<p align="center">
  <a href="docs/wireframes/check-in.webp"><img src="docs/wireframes/check-in.webp" width="31%" alt="Arrival dialog with Mira Demo, no appointment and waiting area 1"></a>
  <a href="docs/wireframes/visit.webp"><img src="docs/wireframes/visit.webp" width="31%" alt="New visit with a call number and an Aufrufen button"></a>
  <a href="docs/wireframes/handover.webp"><img src="docs/wireframes/handover.webp" width="31%" alt="Handover with open tasks, visits and a note field"></a>
</p>

Select **Check-in**, choose **Mira Demo**, **Ohne Termin** (walk-in) and a waiting area, then tap **Einchecken**. The resulting visit card shows a call number. Return to **Übersicht** and open **Schichtübergabe** to find that number among the open items.

**3 · Profiles, calendar and tasks**

<p align="center">
  <a href="docs/wireframes/profile.webp"><img src="docs/wireframes/profile.webp" width="31%" alt="Demo profile with the Termin planen action"></a>
  <a href="docs/wireframes/calendar.webp"><img src="docs/wireframes/calendar.webp" width="31%" alt="Team calendar with a site selector and Termin anlegen"></a>
  <a href="docs/wireframes/tasks.webp"><img src="docs/wireframes/tasks.webp" width="31%" alt="Tasks screen with team, filters and new task action"></a>
</p>

The last row shows three separate destinations. **Termin planen** on a profile keeps that profile selected. **Termin anlegen** in the calendar also works without a profile. Under **Aufgaben**, select the person icon to assign a task.

### Screen flow

**Which screen opens first?** Both start screens offer the [guided tour](#presentation-mode). Exiting it returns to sign-in. A local guest can browse the workspace in read-only mode. A server guest only sees anonymous counts. [MediFlow](app/lib/main.dart) selects the appropriate view before opening the workspace router.

![Start screen with a guided tour, local role selection and server sign-in. Failed sign-in allows a retry.](docs/uml/navigation-en.svg)

[Mermaid source](docs/uml/navigation-en.mmd) · [Session permissions](app/lib/data/session.dart)

**How do I move between screens?** The [Flutter router](app/lib/app/shell.dart) keeps five destinations available in the main workspace. The bottom bar becomes a side rail at 720 logical pixels. These paths are internal Flutter routes. The [HTTP endpoints](#api-endpoints) are listed separately.

- **Übersicht** `/` opens the [dashboard](app/lib/features/dashboard.dart). Editors can open sync status at `/sync` and handover at `/handover`. Server staff also have `/assistant`. Only a signed-in server manager has `/accounts`. Back returns to the dashboard.
- **Patienten** `/patients` opens the [directory](app/lib/features/patients/screen.dart). Select a profile to plan an appointment. With enough space, the list stays visible next to the profile.
- **Wartezimmer** `/queue` opens the [waiting room](app/lib/features/waiting_room/screen.dart). The [check-in dialog](app/lib/features/waiting_room/check_in.dart) opens over this screen.
- **Termine** `/appointments` opens the [calendar](app/lib/features/appointments.dart). Select a day to view appointments or start a booking.
- **Aufgaben** `/tasks` opens the [task list](app/lib/features/tasks.dart). Use **Team** to view staff or choose a task to assign it.

**What happens after check-in?** Cancelling returns to the waiting room without a new visit. If saving fails, the dialog stays open for corrections. After a successful save, the new visit appears in the waiting room. Return to the dashboard to open [shift handover](#shift-handover).

![Check-in from the dashboard, with cancellation, failed save, successful return to the waiting room and a separate handover screen.](docs/uml/check-in-en.svg)

[Mermaid source](docs/uml/check-in-en.mmd) · [Back to contents](#inhaltsverzeichnis)

### Getting started

The benchmark uses Flutter 3.50.3. The UI uses Jonas Theme and follows the system light or dark mode. For Android, install the Flutter SDK and use an emulator or a phone. An iOS simulator requires macOS and Xcode. Android and iOS runners are included. Configure signing in Xcode for a physical iPhone.

Clone the entire repository. Git also fetches [Jonas Theme](#integrating-jonas-theme) during package setup. Open [app](app/) in IntelliJ IDEA with the Flutter plugin and run [lib/main.dart](app/lib/main.dart). Keep [backend](backend/) next to `app/` because the presentation tests compare their examples with the handbook. These tests run without Docker.

Alternatively, run these commands from the repository root.

```sh
cd app
flutter pub get
flutter analyze
flutter test
flutter run
```

By default the app runs locally and makes no requests to the demo server. No API key is required.

### Docker and Docker Compose

**When do I need Docker?** The [standalone demo](#getting-started) and [guided tour](#presentation-mode) run directly in Flutter. For the server demo, Docker Compose runs the shared services on your development computer. The app still runs on your phone or simulator.

![The Flutter app reaches Serverpod on port 8082. PostgreSQL and optional Ollama use separate volumes in the Compose project.](docs/uml/docker-en.svg)

[Mermaid source](docs/uml/docker-en.mmd) · [Compose configuration](backend/compose.yaml) · [Dockerfile](backend/Dockerfile)

- **`server`** exposes the [HTTP endpoints](#api-endpoints) at `http://127.0.0.1:8082/api`. The first image build stage verifies the approved handbook. The second copies the verified snapshot, checks Dart dependencies against the lockfile and runs static analysis. The service runs as `nobody`.
- **`db`** stores accounts, sessions, visits and reservations in PostgreSQL 17. Compose waits for the database health check. The `queue-data` volume keeps the data across restarts.
- **`ollama`** runs under the optional `ai` profile. The [local model setup](#practice-assistant-with-sources) downloads `qwen2.5:1.5b` into the `model-data` volume. Handbook search still returns relevant passages without a model. Only the server publishes a host port.

#### Start and check the server

Start Docker Desktop or Docker Engine with Compose v2. You also need Bash, OpenSSL, curl and jq. Run the following from the repository root.

```sh
cd backend
docker compose version
bash tool/setup.sh
bash tool/smoke.sh
docker compose ps
```

On first use, [001-demo.sql](backend/db/001-demo.sql) initializes the empty database. [setup.sh](backend/tool/setup.sh) then applies migrations 002 through 005 and creates any missing demo accounts. Run the script again after updating the project so existing volumes pick up new tables.

The [smoke test](backend/tool/smoke.sh) first expects `401` without a session. It then signs in as `leitung` and checks that both sites have three sample tickets each. A POST to the read-only summary must return `405`. A successful run exits with code 0.

#### Connect the Flutter app

Open a second terminal at the repository root. For Android, run `adb reverse tcp:8082 tcp:8082` first. Skip this step on the iOS simulator. Start the app in debug mode.

```sh
cd app
flutter pub get
flutter run --dart-define=MEDIFLOW_SYNC=true
```

Sign in with a [demo account](#sign-in-and-roles). Keep the HTTP service bound to `127.0.0.1`. If the connection fails, run `docker compose logs --tail=40 server` in the first terminal to check whether Serverpod is ready.

#### Stop the services and keep the data

Run `docker compose --profile ai down` in the first terminal in `backend/` to stop the stack, including the optional model service. Named volumes persist. Keep the matching `.env` and `.env.accounts` files locally for the lifetime of the database. Keep both out of Git and logs. On Android, remove port forwarding with `adb reverse --remove tcp:8082`.

For an [offline queue test](#queue-synchronization), stop and restart just `server`. PostgreSQL keeps running.

### Troubleshooting startup issues

Run these three commands from [app/](app/). Compare the SDK location under **Flutter** with the one in IntelliJ and check that the device ID matches the selected target.

```sh
flutter doctor -v
flutter pub get
flutter devices
```

<details>
<summary><strong>IntelliJ IDEA has no Flutter run option or reports “No pubspec.yaml file found”</strong></summary>

Open [app/](app/) as the project. It contains [pubspec.yaml](app/pubspec.yaml) and the [lib/main.dart](app/lib/main.dart) entry point. Enable the Flutter and Dart plugins under **Settings → Plugins**. Select the Flutter SDK directory under **Languages & Frameworks → Flutter**. Open `lib/main.dart` and click the green arrow beside `main()`. For a custom run configuration, choose **Flutter** and the same entry point.

</details>

<details>
<summary><strong>Why does IntelliJ IDEA show “android” and “gradle” as separate projects?</strong></summary>

IntelliJ has linked `app/android` as a Gradle project. It also imports Flutter’s build logic as an included build called `gradle` (see [settings.gradle.kts](app/android/settings.gradle.kts)). These are not extra repositories. Collapse the entries if they are just in the way. **Unlink Gradle Project** in the Gradle tool window removes the link without deleting files. Keep it if you use native **Android App** run configurations in IntelliJ. Running `flutter run` from `app/` does not require the IDE link.

</details>

<details>
<summary><strong>Flutter is missing from the terminal or the SDK version is incompatible</strong></summary>

For `flutter: command not found`, add the Flutter SDK’s `bin` directory to your `PATH`. Open a new terminal and restart IntelliJ. Compare `flutter --version` in both terminals. [CI](.github/workflows/flutter.yml) uses Flutter 3.50.3. The [locked packages](app/pubspec.lock) require at least Flutter 3.47.0 and Dart 3.13.0. After switching SDKs, run `flutter pub get` again in `app/`. If the solver mentions `test_api`, first check the active Flutter SDK: `flutter_test` pins that package. The current lockfile contains `test_api` 0.7.14; do not edit it by hand.

</details>

<details>
<summary><strong>Package resolution fails at jonas_theme</strong></summary>

[Jonas Theme](#integrating-jonas-theme) comes from a separate Git repository. Check that Git is available with `git --version`, then run `git ls-remote https://github.com/jonasermert/Blog-App.git HEAD`. A successful check prints a commit ID followed by `HEAD`. If the check fails, verify network and Git access. Run `flutter pub get` again, keeping the pinned revision in the package file.

</details>

<details>
<summary><strong>The Android emulator is missing or Flutter launches the wrong device</strong></summary>

Start a virtual device in Android Studio’s **Device Manager** and wait for the Android home screen. Check `adb devices` and `flutter devices`. For multiple targets, run a command such as `flutter run -d emulator-5554`, replacing the example ID with the one listed. If a USB device shows `unauthorized`, unlock it and approve the debugging prompt for your computer.

</details>

<details>
<summary><strong>The Android build reports an incompatible Java version</strong></summary>

Check which Java installation Flutter uses under **Android toolchain** in `flutter doctor -v`. Compare it with the Gradle JDK in IntelliJ. The [Android build](app/android/app/build.gradle.kts) and CI use Java 17. If the selected version is incompatible, select a JDK 17 installation and check again. If Android licenses are missing, review them with `flutter doctor --android-licenses`.

For `required capabilities: [JAVA_COMPILER]`, also check `javac -version`. A runtime can run `java -version` even if it lacks the compiler. Select a full JDK 17 installation. From `app/android/`, use `./gradlew --version` to confirm which JDK Gradle actually uses.

A warning that mentions `--enable-native-access=ALL-UNNAMED` is a separate issue: it concerns starting Gradle on newer JDKs. In the [local verification run](session-logs/2026-12-22-49.md), the Flutter-generated Gradle launcher set this option and was not checked in. For a reproducible launch, check the selected JDK before changing global JVM options.

</details>

<details>
<summary><strong>The iOS Simulator is missing from the device list</strong></summary>

On macOS, open Xcode and finish its initial setup. Run `open -a Simulator`. If `xcrun simctl list devices available` lists no available iPhone, check for an installed iOS runtime under **Xcode → Settings → Components**. Open a simulated iPhone, wait for the home screen, then run `flutter devices` again and select the iPhone in IntelliJ.

</details>

<details>
<summary><strong>The app opens the standalone demo or reports “Connection refused”</strong></summary>

The [server demo](#sign-in-and-roles) requires a fresh launch in debug mode. Select **MediFlow · Server-Demo** in the IntelliJ project opened at the repository root, set **Additional run args** in your own Flutter configuration to `--dart-define=MEDIFLOW_SYNC=true`, or run `flutter run --dart-define=MEDIFLOW_SYNC=true` from `app/`. Hot reload cannot apply this flag. The sign-in screen should say **Praxiszugang · Server-Demo**.

For connection errors, run `docker compose ps` and `bash tool/smoke.sh` from `backend/` first. If the smoke test passes, restore Android port forwarding with `adb reverse tcp:8082 tcp:8082`. Skip this step on the iOS Simulator. The standalone demo works without a server.

</details>

<details>
<summary><strong>The build stops at “:jni:configureCMakeDebug”</strong></summary>

If Gradle reports a missing CMake version, open **SDK Manager → SDK Tools → Show Package Details** in Android Studio. Select the requested CMake version and **NDK (Side by side)** if required. The `jni` module requested CMake 3.22.1 in the local build. Review the license terms and rerun the build after installation. [Android guide to the NDK and CMake](https://developer.android.com/studio/projects/install-ndk)

</details>

<details>
<summary><strong>“Applies the Kotlin Gradle Plugin” during the Android build</strong></summary>

The project uses **built-in Kotlin** from Android Gradle Plugin 9.3.1. Its default Kotlin 2.2.10 was below Flutter’s 2.2.20 minimum in the [verified debug build](session-logs/2026-12-22-49.md). [settings.gradle.kts](app/android/settings.gradle.kts) pins Kotlin **2.3.20** with `apply false`, without applying the separate Kotlin Android plugin to the app module. Update to the current project revision rather than bypassing Flutter’s version check. The [app module](app/android/app/build.gradle.kts) still targets JVM 17.

1. Stop the running app. Check that IntelliJ uses `app/lib/main.dart` as the Flutter entry point. Compare `flutter --version` with the CI version listed above.
2. Start a fresh build from `app/`.

```sh
flutter pub get
flutter build apk --debug --dart-define=MEDIFLOW_SYNC=true
```

3. Check that the debug APK builds without the warning for the `app` module. If the warning persists, inspect the Gradle file it names for an active `org.jetbrains.kotlin.android` or `kotlin-android` plugin. If Flutter names a third-party plugin, check its version with `flutter pub outdated` and consult the [Flutter migration guide](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers).

</details>

<details>
<summary><strong>macOS reports “zsh: command not found: adb” or the device disconnects</strong></summary>

Flutter can detect an emulator even when the shell cannot find `adb`. Check the Android SDK location with `flutter doctor -v`. Install [Android SDK Platform-Tools](https://developer.android.com/tools/adb) through SDK Manager if needed. For a standard macOS installation, run the following in the current terminal. Adjust the first line if the SDK is installed elsewhere.

```sh
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$ANDROID_HOME/platform-tools:$PATH"
adb version
adb devices
```

Once verified, add the two `export` lines to `~/.zshrc` once. When the target shows `device`, run `adb reverse tcp:8082 tcp:8082` for the server demo. For multiple devices, use a command such as `adb -s emulator-5554 reverse tcp:8082 tcp:8082` with your own device ID. After `Lost connection to device`, check the device status and relaunch the app. The iOS Simulator does not need ADB.

</details>

<details>
<summary><strong>“curl: (52) Empty reply from server” during startup</strong></summary>

The container can already be running while Serverpod is starting. The [smoke test](backend/tool/smoke.sh) retries its first request. If it subsequently prints `true` and exits with status 0, the check passed. If the error persists, run `docker compose ps` and `docker compose logs --tail=50 server` from `backend/`. Then retry `bash tool/smoke.sh`. Keep raw logs private.

</details>

<details>
<summary><strong>Drift reports multiple instances of “Practice”</strong></summary>

[Mitte and Nord, and the standalone and server demos, use separate files](app/lib/data/practice.dart). The guided tour uses its own in-memory databases. Drift reported multiple instances of the same class even though they used separate databases. The app [suppresses this debug warning at startup](app/lib/main.dart); the files and schema are unchanged. If it still appears on app startup, stop the app completely and relaunch the current revision. If data changes unexpectedly, still check whether the same file path is opened more than once.

</details>

<details>
<summary><strong>“Golden … charts.png: Pixel test failed” during flutter test</strong></summary>

The [chart test](app/test/charts_test.dart) compares a rendered widget with a [reference image](app/test/goldens/charts.png). One run reported 3,537 differing pixels (2.46%). This Flutter widget comparison is independent of the Kotlin warning and the README diagrams.

From `app/`, run `flutter test test/charts_test.dart`. If it fails, compare the images under `test/failures/` and check the Flutter version and operating system. The [Flutter documentation](https://api.flutter.dev/flutter/flutter_test/matchesGoldenFile.html) explains potential font rendering differences. Update the reference only after visually confirming an intentional change.

</details>

For further help, see the Flutter guides for [IntelliJ IDEA](https://docs.flutter.dev/tools/android-studio), [Android](https://docs.flutter.dev/platform-integration/android/setup) and [iOS](https://docs.flutter.dev/platform-integration/ios/setup).

### Sign-in and roles

Start the [server demo with Docker Compose](#docker-and-docker-compose) first. That section covers prerequisites, the smoke test and the Flutter launch command.

**How to recognise the server demo**

<p align="center">
  <img src="docs/screenshots/server-login.webp" width="270" alt="MediFlow on iPhone showing the German server demo sign-in screen, empty username and password fields, and buttons to sign in or start the guided tour">
</p>

**Praxiszugang · Server-Demo** indicates that the app started with the server flag. Choose **Anmelden** to try signing in to the service. **Präsentation starten** opens the guided tour without an account. If you see a role picker instead, check the [launch configuration](#troubleshooting-startup-issues).

On first setup, the script generates four passwords in `backend/.env.accounts`. Open the file locally and use the value after the equals sign for your chosen account. Keep the file out of commits, screenshots and logs.

| Username | Role | Site | What to try |
|---|---|---|---|
| `mitte` | Reception | Nürnberg Mitte | Call A12 and request a slot |
| `nord` | Reception | Nürnberg Nord | Open the site queue and view availability for Nord only |
| `leitung` | Practice manager | Both | Switch sites and compare free slots |
| `gast` | Guest | Nürnberg Mitte | Read only the counts of waiting, called and completed tickets |

Open **Konten und Rechte** as `leitung` in the server demo. Create a synthetic reception account for Nord. Sign in on a second device, then change the site to Mitte. This revokes the existing server session. On signing in again, only Mitte is available. Deactivation blocks new logins. Offline clients notice revocation on their next request or when their local session expires. Both the [form](app/lib/features/accounts.dart) and [server](backend/bin/accounts_route.dart) prevent changes to your own account.

**Android emulator · From account creation to role-specific access.** In **Konten und Rechte → Konto anlegen**, the practice manager creates `demo-empfang-nord` with the **Empfang** (reception) role and the **Nürnberg Nord** site (left). The account list shows the active reception account and the separately created `demo-gast-nord` account (centre). After signing in, the guest sees only anonymous waiting-room totals for Nord, not profiles or appointments (right).

<p align="center">
  <img src="docs/screenshots/android-account-form.webp" width="220" alt="Account creation for demo-empfang-nord with the reception role, Nürnberg Nord site and an empty password field">
  <img src="docs/screenshots/android-account-list.webp" width="220" alt="Account management showing demo-empfang-nord and demo-gast-nord as active at Nürnberg Nord">
  <img src="docs/screenshots/android-account-guest.webp" width="220" alt="Guest view for Nürnberg Nord showing only counts of waiting, called and completed tickets">
</p>

The server supplies the role and sites at sign-in. **Sessions last 30 minutes.** The token stays in memory. Restarting requires a new sign-in. The app rechecks the session on resume. During an outage, signed-in staff can keep working locally until expiry. Signing out locks the app immediately. When reachable, the server also revokes the session. Otherwise it expires at the original deadline.

**Upgrading from PR 11** retains existing site files and pending reservations for the server demo. The local demo starts with separate files and reminder identifiers. The [service](backend/README.md) uses local HTTP. Keep it bound to `127.0.0.1`.

### Practice assistant with sources

**A-01 · Can an adapter change its own evidence?** Rewriting a sentence or swapping the active site must return `unavailable` with the original excerpts. Repeat searches must be unchanged. Run `cd backend && dart tool/check_assistant_evidence.dart` for [six offline cases](backend/tool/check_assistant_evidence.dart). Stop release on a mismatch and use search only. Live model quality requires separate review.

**“Wann wird die Post abgeholt?”** The answer to “When is outgoing mail collected?” depends on the active site. The assistant searches eleven sections of a [fictional German handbook](backend/knowledge/handbook.json). Expand **Quelle** below an answer to see the full section, site, identifier and revision date. The sentences used in the answer are highlighted.

| Question in the app | Account | Expected evidence |
|---|---|---|
| Wann wird die Post abgeholt? | `mitte` | M-02 · 13:30 |
| Wann wird die Post abgeholt? | `nord` | N-02 · 14:30 |
| Wer prüft den Monatsbericht? | `leitung` | L-01 · Practice manager |
| Wer prüft den Monatsbericht? | `mitte` or `nord` | No matching evidence |
| Wo ist die Bushaltestelle? | Any staff account | No matching evidence |

**Trying the local model.** Start in the repository root with the [server demo prerequisites](#docker-and-docker-compose). Setup downloads the Ollama container and [Qwen2.5 1.5B](https://ollama.com/library/qwen2.5:1.5b) on first use. Skip the `adb` step on an iOS simulator.

```sh
(cd backend && MEDIFLOW_AI=true bash tool/setup.sh && bash tool/smoke.sh)
adb reverse tcp:8082 tcp:8082
cd app
flutter pub get
flutter run --dart-define=MEDIFLOW_SYNC=true
```

1. Sign in as `leitung` with the locally generated password. Open **Praxisübersicht → Praxisassistent** and select the first example question.
2. Expand **Quelle · M-02**. Go back, switch to **Nürnberg Nord** on the dashboard and ask the same question. The citation changes to **N-02**.
3. Try a question of up to 240 characters. **Verlauf löschen** clears the visible history. The history lives only in this view. The request payload contains just the current question and site.

**Reading the result.** With **Lokale KI**, the model builds an answer from verbatim evidence. The [standard server setup](#docker-and-docker-compose) displays matching passages under **Dokumentensuche**. If the model is unavailable or returns unsupported text, the app labels the original extracts accordingly. With no relevant passage the model is skipped. Guests and the standalone demo have no assistant access.

The assistant covers administrative questions in German. Use fictional data only. [Design and limits](docs/architecture.md#practice-assistant) · [Starting and stopping the service](backend/README.md#local-assistant)

### Queue synchronization

**Patient check-in** · Open the waiting room, search for a synthetic profile and select a waiting area. Choose a scheduled local or confirmed appointment for the Berlin calendar day or select a walk-in. Follow the ticket through call, treatment and completion. Undo is available while waiting. [Drift](app/lib/data/visits.dart) updates the appointment and visit together and prevents a second active visit for the same local profile. The three original example tickets remain separate.

**Live waiting room** · Move and prioritize visits for organizational purposes, call again or mark a no-show. The mean includes only currently waiting check-ins. There is no medical triage. While the dashboard or queue is open, the demo polls Serverpod eight seconds after each cycle. [Synchronization](app/lib/data/visit_sync.dart) sends only a random visit ID, site, arrival, area, stage, priority, call count and revision. Review competing updates before accepting the server version. The paged scan is designed for small demo datasets.

The [server demo](#sign-in-and-roles) synchronizes site, ticket code, stage and version. The same flag enables [appointment reservations](#appointment-reservations). Profiles, booking titles, staff and tasks stay local.

1. Sign in as `mitte` and open the queue. Wait for **Warteliste abgeglichen**.
2. In a second terminal in `backend/`, run `docker compose stop server`. Call a ticket. The app saves the change locally and displays the retry interval.
3. Run `docker compose start server`. The app retries automatically. Tap **Jetzt abgleichen** to request an immediate update.
4. If two edits disagree, the app shows both stages. **Server übernehmen** discards your local change. **Lokal behalten** submits your choice against the last server version you saw. Follow the [single-device conflict demo](backend/README.md#conflict-demo) to try both paths.

The [two-client CI test](app/tool/server_sync_test.dart) uses a disposable database.

### Shift handover

Open the handover from the dashboard. Reception and management can review outstanding tasks and owners, pending confirmations, active visits and sync conflicts, then add a short note. [Drift](app/lib/data/handover.dart) checks the preview again in the write transaction and rejects stale submissions. Expand an entry in the history to acknowledge it once. Acknowledgment records the time and account or demo role while keeping the original snapshot and tasks intact. History stays on this device at the selected site, including in server mode. Use synthetic notes only.

### Appointment reservations

1. Start the [server demo](#docker-and-docker-compose). As `leitung`, open **Termine** and choose a future date. The two site cards show the number of free half-hour slots from 08:00 to 18:00. Tapping a card changes the active site throughout the app.
2. Choose **Termin anlegen** in the calendar or **Termin planen** in a profile. **Vormerken** saves a local request. Only **Bestätigt** indicates a server-confirmed slot. Booking from a profile keeps that profile and site attached.
3. While offline the app shows local availability. Pending requests and cancellations survive a restart. After sign-in the app retries pending work for the sites granted to the account.
4. If the slot is taken (**Zeit bereits belegt**) or has passed (**Zeit verstrichen**), tap **Neue Zeit wählen**. The replacement keeps the title and profile. A pending cancellation releases its local slot once the server acknowledges it.

**Android emulator · From demo profile to confirmed calendar entry.** As `demo-empfang-nord`, use **Patienten → Demoprofil anlegen** to create the fictional profile **Nora Demo**. In the profile, open **Termin planen**, pick the date and 09:30, then select **Vormerken** to request the slot (left). Once the server accepts it, the profile shows **Bestätigt** (centre). Under **Termine**, the 23 December 2026 calendar shows both confirmed bookings in Nord: Nora Demo at 09:30 and Sam Demo at 10:30. This leaves 18 of 20 slots free (right).

<p align="center">
  <img src="docs/screenshots/android-appointment-form.webp" width="220" alt="Booking form for Nora Demo at Nürnberg Nord with 09:30 selected before submitting the request">
  <img src="docs/screenshots/android-appointment-profile.webp" width="220" alt="Nora Demo's profile showing a confirmed appointment from 09:30 to 10:00">
  <img src="docs/screenshots/android-appointment-calendar.webp" width="220" alt="Nürnberg Nord calendar on 23 December 2026 showing two confirmed appointments and 18 available slots">
</p>

Bookings made without sync remain **Nur lokal**. For future appointments retained in older server demo files, use **Bestätigung anfragen** to request confirmation. Enable reminders again after confirmation. The weekly chart counts local and confirmed bookings.

The standalone local demo supports 30- or 60-minute appointments, starting on a 30-minute grid. Overlapping appointments are blocked for the same team member; different people can be booked in parallel. Existing appointments migrate as 30 minutes. Unassigned legacy appointments block all team members. These bookings stay on the device; connected/server reservations keep their existing site-wide 30-minute rules.

Use **Termin-Warteliste** in the local calendar to save a fictional request with a profile, date range, time window, duration and optional staff preference. When a matching local appointment is cancelled, the oldest matching request receives an offer, and that slot stays held until the person responds. Only **Annehmen** creates the local booking. **Ablehnen** or expiry after at most 24 hours or at the appointment start advances the offer to the next matching request. The list and offers stay on this device; no server, SMS or email notifications are sent. Deleting a demo profile also removes its active requests.

Local appointments also have an operational status: **Geplant**, **Angekommen**, **In Bearbeitung** or **Abgeschlossen**. It is separate from **Nur lokal** or **Bestätigt**. The calendar and profile history show the current status; the status history records each change with its timestamp and the active demo role. Corrections are allowed and appended as new events. Server-mode appointment behavior is unchanged, and the local demo role does not identify an individual person.

Reservation requests send the site, time slot, action and an opaque random ID. Other devices only see occupied slots. See the [two-desk booking demo](backend/README.md#appointment-demo).

### Practice time and test matrix

**All appointments use Nürnberg time (`Europe/Berlin`).** The app displays an 08:00 appointment on 1 July at 08:00 even on a phone set to Los Angeles, where it is still 23:00 on the previous day. **Heute** follows the change of date in Nürnberg. An explicitly selected date stays open.

Local staff calendars support 30 and 60 minutes and weekly series. The server has one bookable resource per site. The demo offers **20 appointments of 30 minutes per day** at each site. The first starts at 08:00 and the last runs from 17:30 to 18:00. No holidays are blocked. These are sample rules for the demo. Actual Medic-Center opening hours may differ.

| Case | Expected result |
|---|---|
| 29 March 2026 · clocks move forward | The day lasts 23 hours. 08:00 in Nürnberg is 06:00 UTC. |
| 25 October 2026 · clocks move back | The day lasts 25 hours. 08:00 in Nürnberg is 07:00 UTC. |
| Day boundary | Include the first instant of the day and exclude the following midnight. |
| Open booking dialog | At exactly 08:00 the 08:00 choice disappears. The store rechecks new bookings and retries. |
| Device abroad | The calendar date, slots and wire key stay the same across device zones. |

The [full test matrix](docs/booking-time.md) lists UTC fixtures, edge cases and the local test command. [CI](.github/workflows/flutter.yml) runs the suite in UTC, Berlin, Los Angeles and Tokyo.

### Project structure

![MediFlow with 358 files. The largest circles represent app with 137 files and docs with 110.](docs/project-map-en.svg)

Circle area represents file count, including all subdirectories. [`app/`](app/) contains the most files, while [`docs/`](docs/) takes up the most space at 1.53 MB. The table on the left shows both measures. The `/` circle groups the three files directly in the repository root.

[Snapshot after PR #50](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/tree/c89e178422c475f875de8e59b3e7041e5c793805) · 358 tracked files · 2,716,768 bytes

[`app/`](app/) · [`backend/`](backend/) · [`docs/`](docs/) · [`benchmarks/`](benchmarks/) · [`session-logs/`](session-logs/) · [`tool/`](tool/) · [`agents/`](agents/) · [`.github/`](.github/)

### API endpoints

The [Serverpod demo](backend/bin/main.dart) exposes nine paths and 13 HTTP operations at `http://127.0.0.1:8082`. Select a method and path to open its handler. The standalone app and guided tour work without this server.

The [Flutter client](app/lib/data/demo_http.dart) sends JSON bodies on POST requests. After login it sends `Authorization: Bearer <token>` with each request. **All** includes guests. **Staff** covers reception and managers. The [server](backend/bin/access.dart) restricts each account to its permitted sites. Only managers can access both `center` and `north`.

| Method and path | Access | Query or JSON fields | Result |
|---|---|---|---|
| [`POST /api/login`](backend/bin/access.dart) | No session | `username`, `password` | Token, username, role, sites and `expiresAt` |
| [`GET /api/session`](backend/bin/access.dart) | All | — | Current account and expiry |
| [`POST /api/logout`](backend/bin/access.dart) | All | `{}` | Ends this session and returns `signedOut` set to `true`. |
| [`GET /api/summary`](backend/bin/main.dart) | All | — | Sample ticket counts by status and permitted site |
| [`GET /api/queue`](backend/bin/queue_route.dart) | Staff | `?site=center` | Sample tickets with code, stage and version |
| [`POST /api/queue`](backend/bin/queue_route.dart) | Staff | `site`, `code`, `stage`, `version` | Updated ticket or `409` with current server state |
| [`GET /api/visits`](backend/bin/visits_route.dart) | Staff | `?site=center`, optional `after` | Up to 12 visits ordered by ID |
| [`POST /api/visits`](backend/bin/visits_route.dart) | Staff | `site`, `id`, `arrived`, `area`, `stage`, `priority`, `calls`, `revision` | Visit with server revision or `409` on a conflicting edit |
| [`GET /api/reservations`](backend/bin/reservations_route.dart) | Staff | `?day=YYYY-MM-DD` | Occupied slots for authorized sites without request IDs |
| [`POST /api/reservations`](backend/bin/reservations_route.dart) | Staff | `site`, `id`, `slot`, `action` (`reserve` / `cancel`) | Confirmation or cancellation. `409` for taken or past slots, `422` for a mismatched ID. |
| [`POST /api/assistant`](backend/bin/assistant_route.dart) | Staff | `site`, `question` (up to 240 characters) | `mode` and `sources`. No match returns `mode = none`. |
| [`GET /api/accounts`](backend/bin/accounts_route.dart) | Manager | Optional `?after=mitte` | Up to 20 accounts and `more` for pagination |
| [`POST /api/accounts`](backend/bin/accounts_route.dart) | Manager | `username`, `role`, `scope` plus `password` to create or `active`, `revision` to update | `saved` or `409` for duplicates, stale revisions or self-edits |

**Following a check-in.** A new visit starts with `revision = 0`. The first successful upload returns revision 1. The next edit sends that value back. To load another page, pass the last visit ID as `after`. The [database example](#two-devices-edit-the-same-visit) explains how two devices can disagree. The separate `/api/queue` endpoint only handles the three sample tickets.

**Reading errors.** An invalid or expired session returns `401`. Insufficient role or site access returns `403`. For a reservation, use a 32-character lowercase hexadecimal ID and Berlin local time such as `2032-01-05T09:00`. Changing the slot requires a new ID. The [backend guide](backend/README.md) includes setup and local tests.

### Databases

**How can two reception devices in Mitte show the same visit while the profile stays on the first device?** At check-in, the app generates a random ID for the visit and stores the link to the profile in SQLite. In the server demo, devices identify the same visit by its site and visit ID.

| Task | SQLite on the device | PostgreSQL on the server |
|---|---|---|
| Call a visitor | `visits` with optional profile and appointment links | `demo_visits` keyed by `(site, id)` |
| Reserve a slot | `appointments` with title, profile and optional request ID | `demo_reservations` with `request_id`, site, slot and outcome |
| Update a sample ticket | `tickets` with ticket code and pending changes | `demo_tickets` keyed by `(site, code)` with a version counter |
| Hand over a shift | `handovers` with a note, snapshot and acknowledgement | The handover stays on the reception device. |

#### SQLite and Drift at check-in

[Practice.open](app/lib/data/practice.dart) opens a separate SQLite file for each site and mode. In Mitte, the standalone demo uses `mediflow_demo.sqlite` and the server demo uses `mediflow.sqlite`. Nord adds `_north` before the file extension. The [guided tour](app/lib/features/presentation/run.dart) runs in memory. The files on the device are unencrypted. Use synthetic data only.

![SQLite ER diagram. Appointments can link to a profile and a staff member. Visits can link to a profile and an appointment.](docs/uml/sqlite-en.svg)

[Mermaid source](docs/uml/sqlite-en.mmd) · [Tables and migrations](app/lib/data/practice.dart)

Both ER diagrams show selected columns. **PK** means primary key, **FK** means foreign key and **UK** marks an additional unique key. A circle allows zero related rows, a bar stands for one and a crow’s foot for many.

A walk-in has no `appointment_id`. For a booked visit, [checkIn](app/lib/data/visits.dart) checks that the appointment belongs to the selected profile and falls on the current practice day. Drift sets the appointment status to `arrived` and inserts the visit in one transaction. If the insert fails, SQLite rolls back the status change too.

```dart
await customStatement(
  'INSERT INTO visits(patient_id,appointment_id,area,arrived) VALUES(?,?,?,?)',
  [patient, appointment, area.name, now.millisecondsSinceEpoch],
);
```

The four placeholders bind values in list order. Here, `arrived` stores the arrival time in milliseconds since the Unix epoch. The visit starts with `stage = 'waiting'`. A [partial unique index](app/lib/data/practice.dart) prevents duplicate check-ins.

```sql
CREATE UNIQUE INDEX active_patient ON visits(patient_id)
WHERE stage IN ('waiting','called','treating')
```

Only one visit per profile ID can be waiting, called or in treatment at a time. Voiding a check-in keeps the previous visit on record and lets the profile check in again. The [check-in test](app/test/visits_test.dart) exercises this sequence.

#### What leaves the device?

[visitPayload](app/lib/data/visit_sync.dart) selects the eight fields that the app sends to the server.

```dart
Map<String, Object> visitPayload(Site site, Visit v) => {
  'site': site.name,
  'id': v.id,
  'stage': v.stage.name,
  'area': v.area.name,
  'arrived': v.arrived.millisecondsSinceEpoch,
  'priority': v.priority,
  'calls': v.calls,
  'revision': v.revision,
};
```

When a second device first imports the visit, its `patient_id` and `appointment_id` remain null. Otherwise, matching local profile numbers could link two different people. The local `version` guards against edits from an outdated view. The `revision` represents the last known server state.

#### PostgreSQL and Serverpod

![PostgreSQL ER diagram. Each session belongs to exactly one account via username. An account can have multiple sessions.](docs/uml/postgres-en.svg)

[Mermaid source](docs/uml/postgres-en.mmd) · [Accounts and sessions](backend/db/003-accounts.sql) · [Account management](backend/db/004-account-management.sql)

Before a device can read visits for Mitte, [Serverpod](backend/bin/access.dart) checks the session, account status and access rights. The [SQL migration](backend/db/003-accounts.sql) links each session to exactly one account through `username`.

```sql
CREATE TABLE IF NOT EXISTS demo_sessions (
  token_hash bytea PRIMARY KEY,
  username text NOT NULL REFERENCES demo_accounts(username) ON DELETE CASCADE,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')
);
```

Sessions expire after 30 minutes by default. When an account is deleted, PostgreSQL removes its sessions through `ON DELETE CASCADE`. The same migration then adds a unique UUID called `session_id`. The site in [demo_visits](backend/db/005-visits.sql) scopes access and forms part of the visit key. It is not a foreign key to an account.

#### Two devices edit the same visit

Both devices know revision 1. Device A calls the visitor. Device B tries to void the check-in using the old revision. The [visits route](backend/bin/visits_route.dart) binds the `@` parameters through `pg.Sql.named` and checks the revision as part of the write.

```sql
UPDATE demo_visits SET area=@area,stage=@stage,priority=@priority,calls=@calls,revision=revision+1
WHERE site=@site AND id=@id AND revision=@revision AND arrived=@arrived AND calls<=@calls
AND (stage='waiting' OR (stage='called' AND @stage IN ('called','treating','done','absent'))
OR (stage='treating' AND @stage IN ('treating','done')))
RETURNING *
```

Device A receives revision 2 through `RETURNING`. B’s update now matches zero rows. The status check also prevents voiding a visit once the visitor has been called. The [route](backend/bin/visits_route.dart) reads the current visit again and distinguishes two outcomes.

```dart
final replay = supplied.keys.every(
  (key) => key == 'revision' || supplied[key] == row[key],
);
return _json(replay ? 200 : 409, row);
```

A retry with the same payload receives **HTTP 200**, for example if the original response was lost. B’s conflicting attempt to void the visit receives **HTTP 409**. Reception can compare both versions. The [server test](backend/tool/check_visits.sh) checks retries, conflicts and site boundaries.

**Checking schema changes.** The current Drift schema is version 13. Version 12 introduced visits and version 13 added handovers. The [visit](app/test/visits_test.dart) and [handover](app/test/handover_test.dart) tests open older files, upgrade them and read the saved values after reopening. In PostgreSQL, [001-demo.sql](backend/db/001-demo.sql) initializes the database on first use. The [setup script](backend/tool/setup.sh) also applies migrations 002 through 005 to existing database volumes.

### Key code excerpts

**Programming is my passion.** What I enjoy most about MediFlow is working out what happens when two things happen almost simultaneously. A receptionist cancels an appointment while its confirmation is still in flight. Which database row may change now? When developing with AI, I use counterexamples like this to challenge designs and turn assumptions into tests. [UML and code](#uml-and-code) follows this case down to the SQL condition that decides the outcome.

A receptionist in Nord opens a profile, books a slot and calls a ticket. What happens on the device, and which decisions belong to the server? Each excerpt below comes from the linked source. [A Dart script](tool/check_readme.dart) checks both translations against the source files on every pull request.

#### Why can the next day start after only 23 hours?

The [booking policy](app/lib/domain/booking_schedule.dart) defines opening hours and duration once. Site cards count the same slots the dialog offers. A second schedule with a closed date and 45-minute slots exists only as a test case.

```dart
const appointmentSchedule = BookingSchedule(
  hours: OpeningHours(8 * 60, 18 * 60),
  slotLength: Duration(minutes: 30),
  allowDoubleSlot: true,
);
```

Adding 24 hours to midnight on 29 March 2026 would land at 01:00 the following day in Nürnberg. On 25 October it would miss the last hour. [PracticeTime.midnight](app/lib/domain/booking_schedule.dart) advances the calendar date in the practice zone instead.

```dart
static DateTime midnight(DateTime instant, {int offset = 0}) {
  final day = inBerlin(instant);
  return at(day.year, day.month, day.day + offset);
}
```

The [database query](app/lib/data/reservation_store.dart) binds both midnights as epoch milliseconds. The predicate `start >= ? AND start < ?` assigns each appointment to exactly one calendar day. The [test](app/test/booking_time_test.dart) probes both boundaries at millisecond precision.

#### How does the assistant support its answer?

The assistant combines document retrieval and generation (**retrieval-augmented generation**, or RAG). The [retriever](backend/bin/handbook.dart) filters sections by site and role before calculating how many sections contain each term.

```dart
final allowed = _sections.where((p) => p.readable(site, manager)).toList();
final frequency = <String, int>{};
for (final section in allowed) {
  for (final word in section.words) {
    frequency[word] = (frequency[word] ?? 0) + 1;
  }
}
```

Rare terms carry more weight. Comparing word vectors returns up to two sections. These sections and the current question provide context for the [local model](backend/bin/ollama.dart). Weighted words and curated synonyms keep retrieval simple for this small collection.

The [server](backend/bin/handbook.dart) checks each generated sentence against the retrieved passages.

```dart
final selected = <Passage, List<String>>{};
for (final quote in quotes) {
  final source = evidence.singleWhere((p) => p.sentences.contains(quote));
  (selected[source] ??= []).add(quote);
}
```

`singleWhere` requires exactly one matching passage. An invented time or ambiguous attribution discards the entire model response. The app displays the original extracts instead. This **extractive** approach makes each statement traceable. Readers can use the full passage to check whether the selected sentence answers the question completely.

#### How does a profile stay open when the device unfolds?

The [directory](app/lib/features/patients/screen.dart) keeps the query and selected profile ID in screen state. A `LayoutBuilder` measures the width left after navigation. Once 640 logical pixels are available, the list and details fit side by side.

```dart
final details = selected == null
    ? null
    : PatientProfile(
        key: ValueKey(selected.id),
        patient: selected,
        onClose: closeProfile,
        onEdit: canEdit ? () => edit(selected) : null,
        onRemove: canEdit ? () => remove(selected) : null,
      );
if (!split) return details ?? list;
```

On a narrow screen, `details ?? list` shows the selected profile or falls back to the list. Resizing preserves the ID. The `ValueKey` gives a different profile its own widget state. The [widget test](app/test/directory_test.dart) resizes the window with a profile open.

#### Who decides what the account can access?

The [Riverpod controller](app/lib/data/session.dart) keeps the role and grant from the current session when switching sites. Tapping a site card cannot expand the account's permissions.

```dart
void switchSite(Site site) {
  if (state.expired || !state.sites.contains(site)) {
    throw StateError('Keine Standortfreigabe');
  }
  state = Session(site, state.role, grant: state.grant);
}
```

Direct API calls also pass through [Serverpod's access check](backend/bin/access.dart). The registered `authenticationHandler` looks up the account using the session token hash and checks expiry in PostgreSQL.

```dart
final account = session.authenticated;
if (account is! Account) return Response.unauthorized();
if (!allowGuests && !account.canEdit) return Response.forbidden();
return authorized(AccountRequest(account, request));
```

A missing or invalid session returns **401**. A signed-in guest asking for individual tickets receives **403**. The [queue](backend/bin/queue_route.dart) and [reservation](backend/bin/reservations_route.dart) routes then enforce site access. An attempt by `nord` to update Mitte is rejected even when the ticket code is valid.

<details>
<summary>How does a ticket survive a lost connection?</summary>

[Drift](app/lib/data/practice.dart) writes the stage and the pending flag in one SQL statement. The variables bind input values. A concurrent change or an unresolved conflict can prevent the update. The return value indicates whether exactly one row changed.

```dart
final changed = await customUpdate(
  'UPDATE tickets SET stage=?, pending=1 WHERE code=?'
  '${expected == null ? '' : ' AND stage=?'}'
  '${protectConflict ? ' AND conflict_stage IS NULL' : ''}',
  variables: [
    Variable.withString(stage),
    Variable.withString(code),
    if (expected != null) Variable.withString(expected),
  ],
);
return changed == 1;
```

During sync, [PostgreSQL](backend/bin/queue_route.dart) checks the expected version as part of the write.

```sql
UPDATE demo_tickets SET stage=@stage, version=version+1
WHERE site=@site AND code=@code AND version=@version AND stage<>@stage
RETURNING site, code, stage, version
```

If two devices update A13 from version 0, only one can advance it to version 1. Replaying the same stage succeeds. A different stage with a stale version returns **409** and the current record. The [two-client test](app/tool/server_sync_test.dart) follows the conflict through resolution.

</details>

<details>
<summary>How do bookings stay within a site and avoid duplicate confirmations?</summary>

Before reading pending bookings, the [sync worker](app/lib/data/reservation_sync.dart) checks that the current run is still active. It skips files outside the session's site grant.

```dart
if (!_active(epoch)) return;
if (!ref.read(sessionProvider).sites.contains(entry.key)) continue;
final requests = await entry.value.reservationRequests(entry.key);
```

Suppose the manager queued an offline booking in Mitte and reception in Nord signs in next. The Mitte request stays on the device. The [session test](app/test/session_test.dart) verifies that only the Nord request is submitted.

Two devices can still see the same open slot. The [unique index](backend/db/002-reservations.sql) in PostgreSQL covers confirmed reservations only.

```sql
CREATE UNIQUE INDEX IF NOT EXISTS one_active_reservation
  ON demo_reservations (site, slot) WHERE state = 'confirmed';
```

Each site can confirm a slot once. Cancellation frees it. Keeping the original request ID prevents delayed retries from reviving a cancelled booking. The [concurrency test](backend/tool/check_reservations.sh) checks this sequence.

</details>

### Integrating Jonas Theme

The app gets [`jonas_theme`](app/pubspec.yaml) from `jonasermert/Blog-App`, pinned to the reviewed commit [`2ce90f66`](https://github.com/jonasermert/Blog-App/tree/2ce90f66c9a9cb406c8fd1bdf929ad43785e3903/packages/jonas_theme). The central adapter is in [`app/lib/main.dart`](app/lib/main.dart#L11-L63): it reads the color and text tokens from `AppTheme.light` or `AppTheme.dark` and maps them to MediFlow's existing `material_ui` theme. This covers the color scheme, background, app bar, input fields, dividers and font family. The existing 20-pixel card rounding is preserved.

[`MaterialApp`](app/lib/main.dart#L125-L142) receives both variants and uses `ThemeMode.system`, so the operating system selects the palette. The server, guest, tour and error screens use the same theme values. The [widget test](app/test/app_theme_test.dart) checks both palettes, the font family, card style and system mode.

The class diagram shows how Jonas tokens reach the existing widgets. The sequence diagram shows how both variants are built and how the active one is selected at runtime.

![The adapter maps Jonas Theme colours and typography to the widgets.](docs/uml/theme-adapter-en.svg)

[Mermaid source](docs/uml/theme-adapter-en.mmd)

![At startup the operating system selects one of the two prepared themes.](docs/uml/theme-en.svg)

[Mermaid source](docs/uml/theme-en.mmd)

The adapter translates both Jonas palettes and their text tokens into types already used by MediFlow:

[The theme adapter](app/lib/main.dart):

```dart
ThemeData _appTheme(Brightness brightness) {
  final source = brightness == Brightness.light
      ? jonas_theme.AppTheme.light
      : jonas_theme.AppTheme.dark;
  final colors = source.extension<jonas_theme.TwColorExtension>()!;
  final text = source.extension<jonas_theme.TwTextExtension>()!;
```

Both variants are passed to the app; `ThemeMode.system` follows the device setting:

[Theme selection](app/lib/main.dart):

```dart
theme: _lightTheme,
darkTheme: _darkTheme,
themeMode: ThemeMode.system,
```

`jonas_theme` uses its own Flutter Material types, while MediFlow uses `material_ui`. Therefore the Jonas theme extensions and `TwButton`/`TwCard` cannot be used directly; existing widgets receive the adapted global theme instead. The package specifies `Inter` but does not include a font file. Unless the font is registered separately, Flutter uses the platform fallback.

### UML and code

**Colour key** · On a white background, blue boxes show regular steps, green boxes mark successful outcomes and red boxes flag conflicts, rejections or retries. The labels identify each outcome independently of colour.

**What happens after a tap on “09:00 vormerken”?** The class diagram shows how the app selects an implementation. Read the sequence diagrams from top to bottom. The state diagram shows which responses can still change an appointment. The names match the Dart code.

| Question | UML |
|---|---|
| [Which parts of the app run in the presentation?](#one-interface-for-the-tour-and-the-server-demo) | Class diagram |
| [What stays the same when moving from 09:00 to 09:30?](#one-appointment-with-two-request-ids) | Sequence diagram |
| [Can a late confirmation undo a cancellation?](#cancellation-and-late-confirmation) | State diagram |
| [Which status does the queue keep?](#undo-during-an-upload) | Sequence diagram |
| [Who should see a delayed assistant reply?](#reply-after-a-site-change) | Sequence diagram |

#### One interface for the tour and the server demo

I want the booking conflict to be reproducible every time I give the tour. Switching implementations of [`ReservationApi`](app/lib/data/reservation_api.dart) makes that possible. In the server demo, `ServerpodReservations` talks to the backend over HTTP. In the tour, `TourReservations` replies on the device.

![ReservationSync uses one interface for the tour and the server.](docs/uml/reservation-api-en.svg)

[Mermaid source](docs/uml/reservation-api-en.mmd)

Dashed arrows with hollow triangles point from the implementations to their interface. [`ReservationSync`](app/lib/data/reservation_sync.dart) depends on that interface. It reads outstanding requests from `Practice` and writes the result using the `ReservationStore` Dart extension.

[The tour](app/lib/features/presentation/run.dart) gets its own Riverpod container.

```dart
ProviderContainer createTourDesk(TourReservations reservations) {
  return ProviderContainer(
    overrides: [
      sessionProvider.overrideWith(_TourSession.new),
      serverModeProvider.overrideWithValue(false),
      ticketApiProvider.overrideWithValue(null),
      reservationApiProvider.overrideWithValue(reservations),
    ],
  );
}
```

The key detail is the absence of a parent container. [App startup](app/lib/main.dart) replaces the [in-memory databases](app/lib/data/practice.dart) with local files. The tour inherits none of those overrides. It starts with the reception role on the first read. A [reset](app/lib/features/presentation/screen.dart) changes the widget key. Flutter removes the old state and `dispose()` releases the container and its databases.

<details>
<summary>How can I reproduce one specific conflict?</summary>

[TourReservations.submit](app/lib/features/presentation/run.dart) recognizes two slots on the following day. An unexpected request raises an error.

```dart
@override
Future<ReservationReply> submit(ReservationRequest request) async {
  if (request.site != 'center' || request.cancel) {
    throw StateError('Unerwartete Aktion im Rundgang');
  }
  _taken.add(request.slot);
  if (request.slot == slotKey(first)) return ReservationReply.conflict;
  if (request.slot == slotKey(replacement)) return ReservationReply.confirmed;
  throw StateError('Unbekannte Zeit im Rundgang');
}
```

The first request returns a conflict and the second one receives confirmation. This keeps the scenario available offline. The separate [PostgreSQL concurrency test](backend/tool/check_reservations.sh) checks whether two real clients can secure the same slot.

</details>

#### One appointment with two request IDs

A timeout preserves A. Selecting a replacement creates B. [Booking quality checks](#booking-quality-checks)

**A and B are separate requests for the same local row.** The [booking widget](app/lib/features/presentation/cases.dart) passes the profile ID when saving the first request. The second call only needs the existing appointment and its replacement time. The diagram omits widget updates.

![The 09:00 request fails. A new request secures the 09:30 slot.](docs/uml/booking-en.svg)

[Mermaid source](docs/uml/booking-en.mmd)

[The Workspace controller](app/lib/data/workspace.dart) refreshes observed calendar data after changes and starts synchronization. Changes to the local waitlist also invalidate its provider.

```dart
void _refreshBookings({bool refreshWaitlist = false}) {
  if (!ref.mounted) return;
  ref.invalidate(appointmentsProvider);
  ref.invalidate(dayAvailabilityProvider);
  if (refreshWaitlist) ref.invalidate(appointmentWaitlistProvider);
  ref.read(reservationSyncProvider.notifier).changed();
}
```

Riverpod reloads the data being watched. `changed()` schedules synchronization. If the worker is already busy, it arranges another pass.

[The SQL for a replacement slot](app/lib/data/reservation_store.dart) shows which columns change on the second attempt.

```sql
UPDATE appointments SET start=?, booking_state='pending',
  request_id=lower(hex(randomblob(16))), requested_slot=?
WHERE id=? AND booking_state=? AND start=?
  AND NOT EXISTS(
    SELECT 1 FROM appointments
    WHERE start < ? AND start + duration_minutes * 60000 > ?
      AND id<>?$resourceFilter
  )
```

`id`, `title` and `patient_id` stay intact. SQLite generates a new request ID from 16 random bytes for the replacement slot. Checking the previous time and status prevents a stale view from moving an appointment that has since changed. `NOT EXISTS` checks availability on this device. The [unique index on the server](backend/db/002-reservations.sql) arbitrates between devices.

#### Cancellation and late confirmation

<details>
<summary>Show diagram and code</summary>

During server sync the device keeps the slot occupied while its status is `cancelling`. The initial arrows represent row creation and the end points represent deletion. Appointments in `local`, `conflict` or `expired` can be removed locally.

![A late confirmation cannot reverse a pending cancellation.](docs/uml/reservation-states-en.svg)

[Mermaid source](docs/uml/reservation-states-en.mmd)

The booking response can arrive after the receptionist has tapped **Absagen**. [`applyReservation`](app/lib/data/reservation_store.dart) therefore checks both the request ID and the current state at write time.

```dart
if (request.cancel) {
  if (reply != ReservationReply.cancelled) throw const FormatException();
  await customStatement(
    "DELETE FROM appointments WHERE request_id=? AND booking_state='cancelling'",
    [request.id],
  );
} else {
  final status = switch (reply) {
    ReservationReply.confirmed => BookingStatus.confirmed,
    ReservationReply.expired => BookingStatus.expired,
    ReservationReply.conflict ||
    ReservationReply.cancelled => BookingStatus.conflict,
  };
  await customStatement(
    "UPDATE appointments SET booking_state=? WHERE request_id=? AND booking_state='pending'",
    [status.name, request.id],
  );
}
await recordSuccessfulSync('reservations', DateTime.now());
```

A late confirmation for A cannot find the ID after a move to B. If the receptionist has already cancelled A, its ID still matches but the row is no longer `pending`. Only an acknowledged cancellation removes the row. The [reservation test](app/test/reservations_test.dart) reopens the database and replays this sequence.

</details>

#### Undo during an upload

<details>
<summary>Show diagram and code</summary>

In the server demo, the call for A12 is in flight when the receptionist undoes it. The acknowledgement still refers to the first tap. [QueueController](app/lib/features/waiting_room/queue.dart) stores the ticket code and previous state in a Dart record.

```dart
Future<void> undo() async {
  final previous = _previous;
  if (previous != null) await _write(previous.$1, previous.$2, null);
}
```

`previous.$1` is the code and `previous.$2` is the previous state. Both follow the same write path as the initial call. Passing `null` consumes the single undo step. In the diagram, v0 is the version before the first upload.

![Undo stays pending until the server confirms the waiting status at version 2.](docs/uml/undo-en.svg)

[Mermaid source](docs/uml/undo-en.mmd)

[`QueueSync`](app/lib/features/waiting_room/sync.dart) passes both the sent value and the response to [`mergeTickets`](app/lib/data/ticket_store.dart). This branch runs when the server confirms the exact state that was sent and the local state has since changed.

```dart
// A newer local edit (including undo) still needs its own upload.
await _saveTicket((
  code: local.code,
  stage: local.stage,
  version: remote.version,
), pending: true);
```

The local state stays `waiting`. Its version advances to 1. Setting `pending: true` sends the correction on the next pass. Copying the whole response would put A12 back in the called state. The [undo test](app/test/queue_sync_test.dart) also covers a lost acknowledgement.

</details>

#### Reply after a site change

<details>
<summary>Show diagram and code</summary>

A staff member asks about mail collection in Mitte and switches to Nord during the lookup. The server session can still be valid. The answer for Mitte still belongs to the old view. This diagram covers the [server demo](#practice-assistant-with-sources). [`AskHandbook`](app/lib/data/assistant_api.dart) is the function type used by Flutter.

![The app discards replies after a session change and displays only a current reply.](docs/uml/assistant-en.svg)

[Mermaid source](docs/uml/assistant-en.mmd)

After `PracticeAssistant.ask` returns, the [server route](backend/bin/assistant_route.dart) checks the session again. The parameters come from the original account lookup.

```sql
SELECT 1 FROM demo_sessions s JOIN demo_accounts a USING(username)
WHERE s.session_id=CAST(@id AS uuid) AND s.expires_at > now()
  AND a.active AND a.role=@role AND coalesce(a.site, 'both')=@scope
```

An expired or deleted session, a role change or a change of site permissions yields no match. The route then returns HTTP 401. Even a successful response goes through one more check in Flutter’s [AssistantController](app/lib/features/assistant/controller.dart).

```dart
if (!ref.mounted ||
    run != _generation ||
    !session.canAsk ||
    !identical(session, ref.read(sessionProvider))) {
  return;
}
state = [...history, (question: question, busy: false, reply: reply)];
```

`ref.mounted` checks whether the provider is still alive. The generation counter discards replies after the user clears the conversation. `canAsk` accounts for access expiry. `identical` requires the original session object. Even switching from Mitte to Nord and back creates new objects. The [delayed response test](app/test/assistant_test.dart) covers site changes, clearing and double taps.

</details>

### Project branch history

[Download scrollable view](docs/branches.html?raw=true) · [Open SVG](docs/git-tree.svg) · [Current branches](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/branches)

Open the downloaded HTML file in a browser to scroll the graph independently. On GitHub, expand the diagram below.

<details>
<summary>Show all 39 branches · Snapshot after PR #47</summary>

![MediFlow branch history with main and 38 other branches. Lines connect each source branch to its target.](docs/git-tree.svg)

The most recently opened pull requests appear first. Lines show the target branches of the first 47 pull requests. Consecutive PRs from the same branch share a row. Spacing is schematic.

</details>

### Project timeline in a Gantt chart

On **12–13 December 2026**, the local queue grew into a Flutter demo with server synchronization, a practice assistant and shift handover. The nine bars group the [first 44 pull requests](https://github.com/jonasermert/medi-center-arbeitsprobe/pulls?q=is%3Apr+is%3Amerged+sort%3Acreated-asc). Each bar spans the first PR opening in its group through the last merge. The axis shows Berlin time (CET), including waits and breaks. Active development hours cannot be inferred from these timestamps.

![Gantt chart for PRs 1–44. Calendar extensions overlapped with practice time checks. Android, packages and documentation followed on the second day.](docs/uml/timeline-en.svg)

[Mermaid source](docs/uml/timeline-en.mmd) · [Elapsed time through PR 7](benchmarks/HISTORY.md) · [Session logs](session-logs/)

**Why do the bars overlap?** While [PR 15](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/15) was checking booking rules, other changes added [flexible appointment lengths](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/22) and [recurring appointments](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/23). The [combined review](session-logs/2026-12-12-25.md) therefore had to check how the new calendar features handled the practice time zone.

### Booking quality checks

**B-04** · Deploy the server first. The client now requires the matching request ID on booking and cancellation replies. Availability lists remain free of IDs. A swapped reply keeps the original request pending for retry. Run `dart tool/check_booking_reply.dart` for [210 offline cases](tool/check_booking_reply.dart). Stop rollout on missing IDs and verify the server version.

**W-02** tests acceptance one millisecond before, exactly at and one millisecond after both deadlines. Only the first acceptance before expiry may create a local appointment. Run `bash tool/check_waitlist_mutation.sh` after dependency setup. A disposable copy must fail on the specific deadline assertion.

Two competing requests must produce one confirmation and one conflict. After a lost reply, retry the same ID. A replacement slot requires a new ID, and replies for the old ID must leave it untouched. Run the [offline response controls](backend/tool/test_reservation_result.sh), [Flutter tests](app/test/reservations_test.dart) and [isolated server checks](backend/tool/check_reservations.sh). Record the tested commit, actual results and outstanding device checks before approval. [Session 49](session-logs/2026-12-22-49.md) reports 11 failures in a separate checkout. The figures below describe an earlier run.

### Test cases and results

**Test run on 13 December 2026** · [Revision after PR 44](https://github.com/jonasermert/medi-center-arbeitsprobe/commit/0df1aefffc416fc190998224081d421f40d76715) · Flutter 3.50.2 on Linux · **107 of 107 automated tests passed**. The tables highlight selected checks. One widget test can cover several checks. The three manual checks are counted separately.

**Passed** means the observation matches the expected result. **Failed** means it differs. A booking conflict therefore counts as a pass when the test expects it.

#### Unit tests in Dart

| Test ID | Precondition and action | Expected result | Actual result | Status |
|---|---|---|---|---|
| [UT-01](app/test/booking_time_test.dart) | 29 March 2026 in Berlin. Calculate day boundaries and half-hour slots. | The short day retains all 20 start times. | 23 hours, 20 distinct times from 08:00 to 17:30. | Passed |
| [UT-02](app/test/booking_time_test.dart) | 25 October 2026 in Berlin. Repeat the calculation when clocks go back. | The repeated hour adds no extra slot. | 25 hours, the same 20 distinct times. | Passed |
| [UT-03](app/test/sync_retry_test.dart) | Start two independent retry sequences and reset only the queue. | Delays stay at or below 60 seconds. Bookings keep their own counter. | Queue delays of 2, 4, 8, 16, 32, 60, 60, 60 seconds, then 2 after reset. Booking delays of 2 and 4 seconds. | Passed |

In the [time zone test](app/test/booking_time_test.dart), both clock changes occur before opening time. The interval between local midnights varies while reception hours stay the same.

```dart
final from = PracticeTime.midnight(opening.toLocal());
final until = PracticeTime.midnight(opening.toLocal(), offset: 1);
expect(from.isAtSameMomentAs(start), isTrue);
expect(until.isAtSameMomentAs(end), isTrue);
expect(until.difference(from).inHours, change.hours);

final slots = appointmentSchedule.slots(opening.toLocal()).toList();
expect(slots, hasLength(20));
expect(slots.map(slotKey).toSet(), hasLength(20));
```

`hasLength(20)` alone would accept a list with one duplicate and one missing time. `toSet()` removes duplicate keys, so the second comparison catches that error.

![UML sequence for UT-01 and UT-02. The test compares day boundaries and checks both the number and uniqueness of appointment slots.](docs/uml/test-time-en.svg)

[Mermaid source](docs/uml/test-time-en.mmd) · [Practice time calculations](app/lib/domain/booking_schedule.dart)

#### Flutter UI tests

The [widget tests](app/test/presentation_test.dart) run the tour at 360 × 760 logical pixels. [TourReservations](app/lib/features/presentation/run.dart) supplies both responses locally. The app uses its regular booking flow with Drift. A [separate server test](backend/tool/check_reservations.sh) checks two requests competing for the same slot.

| Test ID | Precondition and action | Expected result | Actual result | Status |
|---|---|---|---|---|
| UI-01 | Station 1. Call A12 and undo the call. | Both counters change and return to their initial values. | Waiting / called moved from 2 / 1 to 1 / 2 and back to 2 / 1. | Passed |
| UI-02 | Station 2. Request 09:00, then 09:30. | A conflict followed by confirmation for the same profile. | Found “Zeit bereits belegt”, then “Bestätigt” and “Profil #1” exactly once each. | Passed |
| UI-03 | With the conflict visible, cancel a reset, then confirm a reset and reopen station 2. | Cancelling keeps the conflict. Reset clears only the tour. | “Zeit bereits belegt” followed by “Noch keine Vormerkung”. The original A12 state and demo profile outside the tour survived. | Passed |

The [test for UI-02](app/test/presentation_test.dart) checks the German text after each tap. `findsOneWidget` fails if a label is missing or appears more than once.

```dart
await _press(tester, '09:00 vormerken');
expect(find.text('Zeit bereits belegt'), findsOneWidget);
await _press(tester, '09:30 anfragen');
expect(find.text('Bestätigt'), findsOneWidget);
expect(find.textContaining('Profil #1'), findsOneWidget);
```

![UML sequence for UI-02. WidgetTester checks the conflict message for request A and the confirmation with the profile for request B.](docs/uml/test-tour-en.svg)

[Mermaid source](docs/uml/test-tour-en.mmd) · [Booking logic in detail](#one-appointment-with-two-request-ids)

#### Manual tests

For the visual review, the reviewer stepped through the Flutter tour using coordinate taps in the widget test window. The linked captures show a 360 × 760 logical pixel viewport. To repeat the checks, select **Präsentation starten** (start presentation), then **Station wählen** (select station). All data is fictional.

| Test ID | Precondition and action | Expected result | Actual result | Status |
|---|---|---|---|---|
| MA-01 | Station 1. Call A12, then undo. | The status and action label agree. | [Called with an undo action](docs/screenshots/queue-called.png), then [waiting with the option to call A12](docs/screenshots/queue-undo.png). | Passed |
| MA-02 | Station 2. Choose 09:00 and then 09:30 for Mira Demo. | The conflict offers an alternative. The confirmation identifies the profile. | [Conflict and 09:30 action](docs/screenshots/booking-conflict.png) followed by [confirmation for profile #1](docs/screenshots/booking-confirmed.png). | Passed |
| MA-03 | Station 4. Expand the Mitte source, switch to Nord and expand its source. | Collection time, cutoff and tray change together. | [M-02](docs/screenshots/handbook-mitte.png) showed 13:30 / 13:15 and the blue tray. [N-02](docs/screenshots/handbook-nord.png) showed 14:30 / 14:15 and the green tray. | Passed |

The [handbook example](app/lib/features/presentation/evidence.dart) uses prepared excerpts. Switching sites gives the source card a new identity through `ValueKey(example.id)`. The previously expanded source therefore closes when the new site appears. Physical device checks with [VoiceOver and TalkBack](docs/calendar-accessibility.md) remain pending.

#### Run the tests locally

From `app/`, the first test command runs the three linked files. The final command runs the full suite including the remaining widget tests.

```sh
flutter pub get
flutter test test/booking_time_test.dart test/sync_retry_test.dart test/presentation_test.dart
flutter test
```

### Tests and benchmarks

Flutter CI reports line coverage and archives `lcov.info` after `flutter test --coverage`. Successful checks unlock integration tests, builds and the [time zone matrix](docs/booking-time.md). See the [calendar accessibility notes](docs/calendar-accessibility.md) and [handbook review process](backend/editorial/README.md). Queue and reservation retries back off from two to sixty seconds and reset on success or session change.

The [presentation tests](app/test/presentation_test.dart) cover all five stations, compare the excerpts with the handbook and verify that a reset leaves existing demo data intact. The [integration test](app/integration_test/reception_test.dart) repeats the booking change and reset in the Flutter engine. A [dedicated workflow](.github/workflows/diagrams.yml) checks the [Mermaid sources](docs/uml/) and their corresponding SVG files.

| Question | Evidence |
|---|---|
| How long did development take? | [1 h 11 min 39 s to the merge of PR 7](benchmarks/HISTORY.md), including CI and waiting. Active work time is unknown. |
| How was team assignment evaluated? | [Local task inspired by Flutter Bench](benchmarks/TASK.md), with four functional checks and two code quality checks. [PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/8) records the effect of formatting fixes. |
| How does the app handle 1,000 profiles? | [MediFlow Bench](benchmarks/README.md) times database operations and scrolling separately. The [scroll comparison](session-logs/2026-12-12-06.md#erster-scrollvergleich) covers both versions of the directory. Download the measurements from [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml). |

The [access tests](backend/tool/check_access.sh) check missing and expired sessions, sign-out and site restrictions against a live server. The [Flutter integration](app/tool/server_access_test.dart) covers reception and guest accounts.

The [Flutter workflow](.github/workflows/flutter.yml) checks the code, builds Android and iOS and runs the reception flow on Linux. With a connected device, run `flutter test integration_test/reception_test.dart` from `app/`. It uses a separate in-memory database. Notification delivery and scrolling still need comparison on physical devices.

### Architecture and roadmap

At a window width of 720 logical pixels the navigation bar moves to the left. The directory uses the **remaining width**. It shows the list and profile side by side when at least 640 logical pixels are available.

The [screen flow](#screen-flow) shows sign-in, check-in and shift handover.

**Data flow.** Drift writes to the selected site's local file. The server demo synchronizes tickets, reserves time slots and serves the handbook. Dashed paths show proposed extensions.

![Riverpod connects the UI to Drift and server services.](docs/uml/data-flow-en.svg)

[Mermaid source](docs/uml/data-flow-en.mmd)

<details>
<summary>Offline queue synchronization</summary>

Only the latest local stage for each ticket is queued. Reception can choose between the local and remote stages when versions diverge.

![Queue sync detects version conflicts and prompts the user to choose a version.](docs/uml/queue-sync-en.svg)

[Mermaid source](docs/uml/queue-sync-en.mmd)

</details>

<details>
<summary>Appointment confirmation and conflicts</summary>

![The desk can change the requested slot or discard the request after a conflict.](docs/uml/slot-conflict-en.svg)

[Mermaid source](docs/uml/slot-conflict-en.mmd)

</details>

<details>
<summary>Practice assistant and source verification</summary>

![Role, site and evidence determine which answer the assistant may show.](docs/uml/evidence-en.svg)

[Mermaid source](docs/uml/evidence-en.mmd)

</details>

### Agents and documentation

Project guides in German · [AI workflow](docs/ai-workflow.md) · [Glossary](docs/glossary.md) · [Test selection](docs/testing.md)

**AI collaboration.** Jonas Ermert defines the requirements and makes release decisions. [OpenAI Codex](https://github.com/codex) contributed code, tests and documentation, including [request ID checks for bookings and cancellations](https://github.com/jonasermert/MediFlow-Medi-Center-Arbeitsprobe/pull/62).

The [session logs](session-logs/) contain sanitized summaries of assignments, decisions and outstanding checks. [Session 25](session-logs/2026-12-12-25.md) covers the calendar integration after PR #28. [Session 11](session-logs/2026-12-12-11.md) covers the presentation and UML checks. [Session 10](session-logs/2026-12-12-10.md) covers the local model test and source verification. [Session 09](session-logs/2026-12-12-09.md) documents sign-in, access checks and verification of code excerpts. [Session 07](session-logs/2026-12-12-07.md) covers offline ticket sync. [Session 08](session-logs/2026-12-12-08.md) documents the concurrent booking tests. [Session 04](session-logs/2026-12-12-04.md) illustrates parallel work with one coordinator and five specialist agents. The original plan describes 25 possible roles. Each session record identifies the actual participants.

<details>
<summary>Original plan · 25 roles and shared review</summary>

![Original plan for 25 roles with a shared review and Jonas making the merge decision.](docs/uml/roles-en.svg)

[Mermaid source](docs/uml/roles-en.mmd)

</details>

[Architecture notes](docs/architecture.md) · [Contributor instructions](AGENTS.md) · [Roles](agents/) · [Source code](app/lib/)

The project code has no distribution license. The icon is adapted from [Lucide Heart Pulse](https://lucide.dev/icons/heart-pulse). See the [icon license](app/assets/LICENSE-lucide.txt).

[Back to contents](#inhaltsverzeichnis) · [Deutsch](#deutsch)
