# MediFlow Mobile · Medic-Center Nürnberg

## Inhaltsverzeichnis

| [Deutsch](#deutsch) | [English](#english) |
|---|---|
| [Rundgang durch die App](#rundgang) | [App walkthrough](#walkthrough) |
| [Installation](#installation) | [Getting started](#getting-started) |
| [Anmeldung und Rollen](#anmeldung-und-rollen) | [Sign-in and roles](#sign-in-and-roles) |
| [Praxisassistent mit Quellen](#praxisassistent-mit-quellen) | [Practice assistant with sources](#practice-assistant-with-sources) |
| [Wartezimmer abgleichen](#wartezimmer-abgleichen) | [Queue synchronization](#queue-synchronization) |
| [Termine reservieren](#termine-reservieren) | [Appointment reservations](#appointment-reservations) |
| [Wichtige Codefragmente](#wichtige-codefragmente) | [Key code excerpts](#key-code-excerpts) |
| [Tests und Messwerte](#tests-und-messwerte) | [Tests and benchmarks](#tests-and-benchmarks) |
| [Architektur und Planung](#architektur-und-planung) | [Architecture and roadmap](#architecture-and-roadmap) |
| [Agenten und Dokumentation](#agenten-und-dokumentation) | [Agents and documentation](#agents-and-documentation) |

## Deutsch

<img src="app/assets/mediflow.png" alt="MediFlow" width="80">

**MediFlow ist meine Flutter-Arbeitsprobe für die Bewerbung beim Medic-Center Nürnberg.** Zwei Empfangsplätze wollen denselben Termin buchen. Während einer davon offline ist, vergibt der andere den letzten freien Platz. MediFlow hält beide Anfragen fest, zeigt den Konflikt nach dem Abgleich und bietet eine Ersatzzeit an. Dabei bleiben Titel und Profil auf dem jeweiligen Gerät.

Für einen ersten Eindruck genügt die [lokale Flutter-App](#installation). Die [Server-Demo](#anmeldung-und-rollen) ergänzt Anmeldung, Standortrechte und den Abgleich über Serverpod und PostgreSQL. Der [Praxisassistent](#praxisassistent-mit-quellen) beantwortet Fragen aus dem fiktiven Handbuch des gewählten Standorts. Die [Codebeispiele](#wichtige-codefragmente) zeigen, wie Flutter, Riverpod und Drift zusammenspielen.

Die Demo ist ein eigenständiges Bewerbungsprojekt. Sie bildet keine bestätigten internen Abläufe des Medic-Centers ab. **Bitte ausschließlich erfundene Daten verwenden.** Die SQLite-Dateien sind unverschlüsselt. In der lokalen Demo wird die Rolle frei gewählt. Die App ist für den klinischen Einsatz ungeeignet.

### Rundgang

Starte die App für diesen Rundgang ohne Serveroption. Mit den fiktiven Beispieldaten kannst du eine Schicht am Empfang durchspielen.

1. **Schicht beginnen.** Wähle **Nürnberg Mitte** und **Empfang** und tippe auf **Demo starten**. Beim ersten Start warten zwei Tickets, eines ist bereits aufgerufen. Die Kartei enthält drei Demoprofile.
2. **Ticket aufrufen.** Öffne **Zur Warteliste**, rufe A12 auf und schließe es ab. Der Pfeil **Rückgängig** stellt den vorherigen Status wieder her. Beim Neustart bleibt der Ticketstatus erhalten, die Rückgängig-Funktion beginnt von vorn.
3. **Profil finden.** Suche unter **Patienten** nach `Mira` oder `#1`. Bei gleichen Namen unterscheidet die Nummer die Profile. Öffne das Profil und verändere die Fensterbreite. Wenn genügend Platz vorhanden ist, stehen Liste und Profil nebeneinander. Auswahl und Suchtext bleiben erhalten.
4. **Direkt buchen.** Tippe im Profil auf **Termin planen**, wähle den Tag, einen fiktiven Titel und eine freie Uhrzeit. Nach dem Speichern erscheint die Buchung im Profil und im Kalender. Über **Termine** kannst du auch ohne Profil buchen. Pro Standort gibt es zwischen 08:00 und 18:00 Uhr jeweils einen Platz je halber Stunde.
5. **Erinnerung ausprobieren.** Öffne unter **Termine** eine Buchung, die mehr als 15 Minuten in der Zukunft liegt. Über die Glocke lässt sich eine lokale Erinnerung aktivieren. Sie enthält weder Namen noch Termintitel. Eine Stornierung entfernt die geplante Erinnerung.
6. **Aufgabe zuweisen.** Öffne **Aufgaben → Team**, lege ein fiktives Teammitglied an und weise ihm eine Aufgabe zu. Die Übersicht zeigt offene Aufgaben ohne Zuordnung, den Fortschritt im Team und die Termine der nächsten sieben Tage.
7. **Standort und Rolle prüfen.** Wechsle über das Standort-Symbol der Übersicht zu **Nürnberg Nord**. Die Änderungen aus Mitte bleiben dort getrennt. Melde dich ab und öffne die Demo als **Gast**, um die Leseansicht zu prüfen.

Über das Personensymbol mit Plus legst du ein Profil an. Im Profil findest du Bearbeiten und Löschen. Löschst du ein Profil oder ein Teammitglied, bleiben bestehende Termine beziehungsweise Aufgaben ohne Zuordnung erhalten. Das Löschen des App-Speichers entfernt die lokalen Demodaten und alle noch nicht übertragenen Änderungen.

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

Die App startet standardmäßig ohne Netzwerkzugriff auf den Demo-Server. Du brauchst keinen API-Schlüssel.

### Anmeldung und Rollen

Für die **Server-Demo** brauchst du Docker Compose, Bash, OpenSSL, curl und jq. Starte im Repository-Stamm. Die Zeile mit `adb` gilt für ein Android-Gerät per USB oder den Android-Emulator. Im iOS-Simulator entfällt sie.

```sh
(cd backend && bash tool/setup.sh && bash tool/smoke.sh)
adb reverse tcp:8082 tcp:8082
cd app
flutter pub get
flutter run --dart-define=MEDIFLOW_SYNC=true
```

Die Einrichtung erzeugt die vier Passwörter beim ersten Start in `backend/.env.accounts`. Öffne die Datei lokal und verwende den Wert rechts vom Gleichheitszeichen für das gewählte Konto. Halte die Datei aus Commits, Screenshots und Protokollen heraus.

| Benutzername | Rolle | Standort | Was du ausprobieren kannst |
|---|---|---|---|
| `mitte` | Empfang | Nürnberg Mitte | A12 aufrufen und einen Termin vormerken |
| `nord` | Empfang | Nürnberg Nord | Eigene Warteliste öffnen und nur freie Zeiten in Nord sehen |
| `leitung` | Praxisleitung | Beide | Standorte wechseln und freie Zeiten vergleichen |
| `gast` | Gast | Nürnberg Mitte | Nur die Anzahl wartender, aufgerufener und erledigter Tickets abrufen |

Die App übernimmt Rolle und Standorte beim Anmelden vom Server. **Eine Sitzung dauert 30 Minuten.** Das Token bleibt im Arbeitsspeicher. Beim Neustart ist eine neue Anmeldung erforderlich. Beim Zurückkehren in die App wird die Sitzung erneut geprüft. Bei einem Netzausfall können angemeldete Mitarbeitende bis zum Ablauf lokal weiterarbeiten. Abmelden sperrt die App sofort. Ist der Dienst erreichbar, widerruft er die Sitzung auch auf dem Server. Andernfalls läuft sie dort zum ursprünglichen Zeitpunkt ab.

**Beim Umstieg von PR 11** behält die Server-Demo die bisherigen Standortdateien einschließlich offener Reservierungen. Die lokale Demo startet mit eigenen Dateien und getrennten Erinnerungen. Der [Dienst](backend/README.md) verwendet HTTP auf dem lokalen Rechner. Lass ihn an `127.0.0.1` gebunden.

### Praxisassistent mit Quellen

**„Wann wird die Post abgeholt?“** Dieselbe Frage hat je nach Standort eine andere Antwort. Der Assistent durchsucht elf Abschnitte im [fiktiven Praxishandbuch](backend/knowledge/handbook.json). Öffne unter der Antwort die **Quelle**, um den vollständigen Abschnitt mit Standort, Kennung und Versionsdatum zu lesen. Die verwendeten Sätze sind hervorgehoben.

| Frage | Anmeldung und Standort | Erwarteter Beleg |
|---|---|---|
| Wann wird die Post abgeholt? | `mitte` | M-02 · 13:30 Uhr |
| Wann wird die Post abgeholt? | `nord` | N-02 · 14:30 Uhr |
| Wer prüft den Monatsbericht? | `leitung` | L-01 · Praxisleitung |
| Wer prüft den Monatsbericht? | `mitte` oder `nord` | Kein passender Beleg |
| Wo ist die Bushaltestelle? | Jedes Praxiskonto | Kein passender Beleg |

**So probierst du die lokale KI aus.** Starte im Repository-Stamm mit den [Voraussetzungen der Server-Demo](#anmeldung-und-rollen). Die Einrichtung lädt einmalig den Ollama-Container und das Sprachmodell [Qwen2.5 1.5B](https://ollama.com/library/qwen2.5:1.5b). Im iOS-Simulator entfällt der `adb`-Befehl.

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

**So liest du das Ergebnis.** Bei **Lokale KI** stellt das Modell die Antwort aus wörtlich belegten Sätzen zusammen. Beim normalen [Serverstart](#anmeldung-und-rollen) erhältst du unter **Dokumentensuche** die vollständigen Treffer. Ist das Modell nicht erreichbar oder liefert es unbelegte Sätze, erscheinen gekennzeichnete Originalauszüge. Ohne passenden Abschnitt entfällt der Modellaufruf. Die freie lokale Demo und der Gastzugang haben keinen Zugriff.

Der Assistent beantwortet organisatorische Fragen auf Deutsch. Verwende ausschließlich fiktive Angaben. [Technischer Ablauf und Grenzen](docs/architecture.md#practice-assistant) · [Dienst starten und beenden](backend/README.md#local-assistant)

### Wartezimmer abgleichen

Die [Server-Demo](#anmeldung-und-rollen) gleicht Ticketcode, Standort, Status und Version ab. Dieselbe Startoption aktiviert die [Terminreservierung](#termine-reservieren). Profile, Termintitel, Team und Aufgaben bleiben lokal.

1. Melde dich als `mitte` an und öffne die Warteliste. Warte auf **Warteliste abgeglichen**.
2. Stoppe in einem zweiten Terminal im Ordner `backend/` den Dienst mit `docker compose stop server`. Rufe ein Ticket auf. Die App speichert die Änderung lokal und zeigt den nächsten Versuch an.
3. Starte den Dienst mit `docker compose start server`. Die App versucht den Abgleich automatisch erneut. **Jetzt abgleichen** startet ihn sofort.
4. Bei unterschiedlichen Änderungen am selben Ticket zeigt die App beide Stände. Mit **Server übernehmen** verwirfst du die lokale Änderung. **Lokal behalten** sendet deine Auswahl mit der zuletzt gesehenen Serverversion. Eine [Anleitung zum Nachstellen eines Konflikts](backend/README.md#conflict-demo) zeigt den Ablauf mit einem Gerät.

Die [CI-Prüfung mit zwei Flutter-Clients](app/tool/server_sync_test.dart) nutzt eine eigene Testdatenbank.

### Termine reservieren

1. Starte die [Server-Demo](#anmeldung-und-rollen). Melde dich als `leitung` an. Öffne den Kalender unter **Termine** und wähle einen zukünftigen Tag. Die beiden Standortkarten zeigen an, wie viele halbstündige Zeiten zwischen 08:00 und 18:00 Uhr frei sind. Mit einem Tipp auf eine Karte wechselst du den aktiven Standort der App.
2. Tippe auf **Termin anlegen** oder im Profil auf **Termin planen**. Mit **Vormerken** speicherst du den Termin zuerst auf dem Gerät. Erst **Bestätigt** bedeutet, dass der Server die Zeit vergeben hat. Die Buchung aus dem Profil bleibt dem gewählten Profil und Standort zugeordnet.
3. Ohne Verbindung zeigt die App den Gerätestand an. Vorgemerkte Termine und Absagen überstehen einen Neustart. Nach der Anmeldung holt die App den Abgleich für die freigegebenen Standorte nach.
4. Bei **Zeit bereits belegt** oder **Zeit verstrichen** führt **Neue Zeit wählen** zur Ersatzauswahl. Titel und Profil bleiben erhalten. Eine ausstehende Absage gibt das Zeitfenster lokal erst nach der Serverantwort frei.

Ohne Serveroption bleiben Buchungen **Nur lokal**. Für ältere lokale Einträge in den Standortdateien der Server-Demo kannst du bei zukünftigen Terminen **Bestätigung anfragen** wählen. Aktiviere Erinnerungen nach der Bestätigung erneut. Die Wochenübersicht zählt lokale und bestätigte Termine.

Die Demo verwendet Nürnberger Ortszeit. Verwende auf beiden Testgeräten die Zeitzone **Europe/Berlin**. Der Server verarbeitet Standort, Zeitfenster, Aktion und eine zufällige Kennung. Andere Geräte sehen ausschließlich belegte Zeiten. Die [Anleitung zum Doppelbuchungstest](backend/README.md#appointment-demo) zeigt den Ablauf an zwei Empfangsplätzen.

### Wichtige Codefragmente

Der Empfang in Nord öffnet ein Profil, bucht einen Termin und ruft ein Ticket auf. Was passiert auf dem Gerät, und welche Entscheidungen trifft der Server? Die folgenden Ausschnitte stammen direkt aus dem verlinkten Quellcode. [Ein Dart-Skript](tool/check_readme.dart) gleicht beide Sprachfassungen bei jedem Pull Request mit den Quelldateien ab.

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

### Tests und Messwerte

| Frage | Ergebnis oder Prüfmöglichkeit |
|---|---|
| Wie lange dauerte die Umsetzung? | [1 h 11 min 39 s bis zum Merge von PR 7](benchmarks/HISTORY.md), einschließlich CI und Wartezeiten. Die aktive Arbeitszeit ist unbekannt. |
| Wie wurde die Teamfunktion bewertet? | [Eigene Aufgabe nach dem Vorbild von Flutter Bench](benchmarks/TASK.md). Vier Funktionsprüfungen und zwei Qualitätsprüfungen. Der [Vergleich in PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/8) zeigt die Auswirkungen einer Formatkorrektur. |
| Wie läuft die App mit 1.000 Profilen? | [MediFlow Bench](benchmarks/README.md) misst Datenbankoperationen und Scrollen getrennt. Der [Scrollvergleich](session-logs/2026-12-12-06.md#erster-scrollvergleich) zeigt die Werte vor und nach dem Umbau der Kartei. [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml) stellt Messdaten zum Download bereit. |

Die [Zugriffstests](backend/tool/check_access.sh) prüfen fehlende und abgelaufene Sitzungen, das Abmelden und gesperrte Standorte gegen den laufenden Server. Die [Flutter-Integration](app/tool/server_access_test.dart) prüft den Zugang von Empfang und Gast.

Der [Flutter-Workflow](.github/workflows/flutter.yml) prüft den Code, baut Android und iOS und führt den Empfangsablauf unter Linux aus. Mit einem verbundenen Gerät startest du im Ordner `app/` den Test über `flutter test integration_test/reception_test.dart`. Er verwendet eine eigene Datenbank im Arbeitsspeicher. Für Benachrichtigungen und Scrollverhalten steht der Vergleich mit echten Geräten aus.

### Architektur und Planung

Ab 720 logischen Pixeln Fensterbreite wechselt die Navigation an den linken Rand. Die Kartei entscheidet anhand ihres **verfügbaren Platzes**. Ab 640 logischen Pixeln neben der Navigation kann sie Liste und Profil gleichzeitig zeigen.

**Navigation**

```mermaid
flowchart TD
  Login["Lokale Demo oder Anmeldung"] --> Access{"Zugang"}
  Access -->|Servergast| Counts["Anonyme Ticketzahlen"]
  Access -->|Praxiskonto oder lokale Demo| Home["Praxisübersicht"]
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
  Home -->|Praxiskonto| Assistant["Praxisassistent"]
  Assistant --> Docs["Handbuch und Quellen"]
```

**Datenfluss.** Die App schreibt über Drift in die lokale Datei des ausgewählten Standorts. Die Server-Demo ergänzt den Abgleich von Tickets und Reservierungen sowie den Zugriff auf das Praxishandbuch. Gestrichelte Verbindungen zeigen geplante Erweiterungen.

```mermaid
flowchart TD
  UI["Flutter und Material UI"] --> Routes["GoRouter"]
  Routes --> State["Riverpod"]
  State --> Logic["Controller und Dienste"]
  Logic --> Local["Drift"]
  Local --> DB["SQLite pro Standort"]
  Logic <--> Client["Tickets, Reservierungen und Fragen"]
  Client <--> Server["Serverpod"]
  Server --> Auth["Sitzung und Standort prüfen"]
  Auth --> PG["PostgreSQL"]
  Server -.-> Cache["Redis"]
  Auth --> KB["Freigegebene Abschnitte"]
  KB --> AI["Lokales Modell bei aktivierter KI"]
```

<details>
<summary>Offline-Synchronisierung im Wartezimmer</summary>

Für jedes Ticket zählt der zuletzt lokal gespeicherte Status. Der Empfang kann bei abweichenden Versionen den lokalen oder den entfernten Stand wählen.

```mermaid
flowchart TD
  Edit["Änderung"] --> Store["Lokal speichern"]
  Store --> UI["Anzeige aktualisieren"]
  Store --> Queue["Ausstehende Änderungen"]
  Queue --> Online{"Server erreichbar?"}
  Online -->|Nein| Retry["Später versuchen"]
  Retry --> Queue
  Online -->|Ja| Fetch["Serverstand laden"]
  Fetch --> Diff{"Version abweichend?"}
  Diff -->|Nein| Send["Status mit Version senden"]
  Diff -->|Ja| Same{"Gleicher Status?"}
  Same -->|Ja| Confirm["Bestätigen"]
  Same -->|Nein| Review{"Stand auswählen"}
  Send -->|409| Review
  Send -->|200| Confirm
  Review -->|Lokal| Queue
  Review -->|Server| Confirm
```

</details>

<details>
<summary>Terminreservierung und Konflikte</summary>

```mermaid
flowchart TD
  Pick["Standort und Zeit wählen"] --> Save["Lokal vormerken"]
  Save --> Send{"Server erreichbar?"}
  Send -->|Nein| Retry["Später erneut senden"]
  Retry --> Send
  Send -->|Ja| Claim{"Zeit noch frei?"}
  Claim -->|Ja| Confirm["Bestätigt"]
  Claim -->|Nein| Conflict["Belegt oder verstrichen"]
  Conflict -->|Ersatzzeit| Pick
  Conflict -->|Verwerfen| Remove["Vormerkung entfernen"]
  Save -->|Absagen| Cancel["Absage vormerken"]
  Confirm -->|Absagen| Cancel
  Cancel -->|Bestätigt| Released["Zeit freigeben"]
```

</details>

<details>
<summary>Praxisassistent und Quellenprüfung</summary>

```mermaid
flowchart TD
  Chat["Frage aus Flutter"] --> Access{"Konto und Standort erlaubt?"}
  Access -->|Nein| Deny["Anfrage ablehnen"]
  Access -->|Ja| Scope["Handbuch nach Rolle und Standort filtern"]
  Scope --> Search["Wortvektoren vergleichen"]
  Search --> Match{"Belege gefunden?"}
  Match -->|Nein| Stop["Kein passender Beleg"]
  Match -->|Ja| Enabled{"Lokale KI aktiv?"}
  Enabled -->|Nein| Extract["Originalauszüge"]
  Enabled -->|Ja| Model["Antwort aus Belegsätzen bilden"]
  Model --> Check{"Jeder Satz eindeutig belegt?"}
  Check -->|Nein oder Ausfall| Extract
  Check -->|Ja| Answer["Geprüfte Sätze"]
  Extract --> Cite["Quellen aufklappen"]
  Answer --> Cite
```

</details>

### Agenten und Dokumentation

Die [Session-Logs](session-logs/) dokumentieren Aufträge, Entscheidungen und offene Prüfungen als bereinigte Zusammenfassungen. [Sitzung 10](session-logs/2026-12-12-10.md) zeigt den automatisierten Test mit lokalem Sprachmodell und die Prüfung der Quellen. [Sitzung 09](session-logs/2026-12-12-09.md) dokumentiert die Anmeldung, die Zugriffsprüfung und den Abgleich der Codeausschnitte. [Sitzung 07](session-logs/2026-12-12-07.md) beschreibt den Offline-Abgleich der Tickets. [Sitzung 08](session-logs/2026-12-12-08.md) zeigt, wie die konkurrierenden Buchungen getestet wurden. Ein Beispiel für parallele Arbeit ist [Sitzung 04](session-logs/2026-12-12-04.md) mit einem koordinierenden Agenten und fünf spezialisierten Agenten. Die ursprüngliche Planung beschreibt 25 mögliche Rollen. Die tatsächliche Besetzung steht im jeweiligen Protokoll.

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

**MediFlow is my Flutter work sample for Medic-Center Nürnberg.** Two reception desks try to book the same slot. While one is offline, the other secures the last opening. MediFlow saves both requests, shows the conflict after sync and offers a replacement time. Each device keeps the booking title and profile locally.

Start with the [local Flutter app](#getting-started). The [server demo](#sign-in-and-roles) adds sign-in, site permissions and synchronization through Serverpod and PostgreSQL. The [practice assistant](#practice-assistant-with-sources) answers questions using the selected site’s fictional handbook. The [code excerpts](#key-code-excerpts) show how Flutter, Riverpod and Drift work together.

This independent application project does not describe verified internal procedures at Medic-Center. **Use fictional data only.** SQLite files are unencrypted. The local demo lets you choose a role freely. The app is unsuitable for clinical use. The walkthrough keeps the German labels shown in the app.

### Walkthrough

Run the app without the server flag for this walkthrough. The built-in fixtures let you try a typical shift at reception.

1. **Start a shift.** Choose **Nürnberg Mitte** and **Empfang** (reception), then tap **Demo starten**. A fresh database has two waiting tickets, one called ticket and three profiles.
2. **Call a ticket.** Open **Zur Warteliste**, call A12 and mark it complete. Use **Rückgängig** to undo the last change. Restarting keeps ticket status and resets undo history.
3. **Find a profile.** Open **Patienten** and search for `Mira` or `#1`. IDs distinguish people with identical names. Select the profile and resize the window. The list and profile appear side by side when space allows. The selection and search text survive resizing.
4. **Book directly.** Tap **Termin planen** in the profile. Choose a day, a fictional title and an available time. The saved booking appears in both the profile and the calendar. **Termine** also allows bookings without a linked profile. Each site has one slot per half hour between 08:00 and 18:00.
5. **Try reminders.** In **Termine**, find a booking more than 15 minutes away. Tap the bell to opt into a local reminder. The notification omits names and appointment titles. Cancelling a booking removes its scheduled reminder.
6. **Assign a task.** Open **Aufgaben → Team**, create a fictional team member and assign a task. The overview shows unassigned tasks, team progress and the next seven days of appointments.
7. **Check sites and roles.** Use the dashboard location icon to switch to **Nürnberg Nord**. Changes made in Mitte stay there. Sign out and choose **Gast** to check read-only access.

Use the person-plus icon to add a profile. Open a profile to edit or delete it. Removing a profile or team member leaves bookings or tasks unassigned. Clearing app storage deletes local changes, including any pending uploads.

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

By default the app runs locally and makes no requests to the demo server. No API key is required.

### Sign-in and roles

The **server demo** requires Docker Compose, Bash, OpenSSL, curl and jq. Run the following from the repository root. The `adb` step is for a USB-connected Android device or emulator. Skip it on the iOS simulator.

```sh
(cd backend && bash tool/setup.sh && bash tool/smoke.sh)
adb reverse tcp:8082 tcp:8082
cd app
flutter pub get
flutter run --dart-define=MEDIFLOW_SYNC=true
```

On first setup, the script generates four passwords in `backend/.env.accounts`. Open the file locally and use the value after the equals sign for your chosen account. Keep the file out of commits, screenshots and logs.

| Username | Role | Site | What to try |
|---|---|---|---|
| `mitte` | Reception | Nürnberg Mitte | Call A12 and request a slot |
| `nord` | Reception | Nürnberg Nord | Open the site queue and view availability for Nord only |
| `leitung` | Practice manager | Both | Switch sites and compare free slots |
| `gast` | Guest | Nürnberg Mitte | Read only the counts of waiting, called and completed tickets |

The server supplies the role and sites at sign-in. **Sessions last 30 minutes.** The token stays in memory. Restarting requires a new sign-in. The app rechecks the session on resume. During an outage, signed-in staff can keep working locally until expiry. Signing out locks the app immediately. When reachable, the server also revokes the session. Otherwise it expires at the original deadline.

**Upgrading from PR 11** retains existing site files and pending reservations for the server demo. The local demo starts with separate files and reminder identifiers. The [service](backend/README.md) uses local HTTP. Keep it bound to `127.0.0.1`.

### Practice assistant with sources

**“Wann wird die Post abgeholt?”** The answer to “When is outgoing mail collected?” depends on the active site. The assistant searches eleven sections of a [fictional German handbook](backend/knowledge/handbook.json). Expand **Quelle** below an answer to see the full section, site, identifier and revision date. The sentences used in the answer are highlighted.

| Question in the app | Account | Expected evidence |
|---|---|---|
| Wann wird die Post abgeholt? | `mitte` | M-02 · 13:30 |
| Wann wird die Post abgeholt? | `nord` | N-02 · 14:30 |
| Wer prüft den Monatsbericht? | `leitung` | L-01 · Practice manager |
| Wer prüft den Monatsbericht? | `mitte` or `nord` | No matching evidence |
| Wo ist die Bushaltestelle? | Any staff account | No matching evidence |

**Trying the local model.** Start in the repository root with the [server demo prerequisites](#sign-in-and-roles). Setup downloads the Ollama container and [Qwen2.5 1.5B](https://ollama.com/library/qwen2.5:1.5b) on first use. Skip the `adb` step on an iOS simulator.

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

**Reading the result.** With **Lokale KI**, the model builds an answer from verbatim evidence. The [standard server setup](#sign-in-and-roles) displays matching passages under **Dokumentensuche**. If the model is unavailable or returns unsupported text, the app labels the original extracts accordingly. With no relevant passage the model is skipped. Guests and the standalone demo have no assistant access.

The assistant covers administrative questions in German. Use fictional data only. [Design and limits](docs/architecture.md#practice-assistant) · [Starting and stopping the service](backend/README.md#local-assistant)

### Queue synchronization

The [server demo](#sign-in-and-roles) synchronizes site, ticket code, stage and version. The same flag enables [appointment reservations](#appointment-reservations). Profiles, booking titles, staff and tasks stay local.

1. Sign in as `mitte` and open the queue. Wait for **Warteliste abgeglichen**.
2. In a second terminal in `backend/`, run `docker compose stop server`. Call a ticket. The app saves the change locally and displays the retry interval.
3. Run `docker compose start server`. The app retries automatically. Tap **Jetzt abgleichen** to request an immediate update.
4. If two edits disagree, the app shows both stages. **Server übernehmen** discards your local change. **Lokal behalten** submits your choice against the last server version you saw. Follow the [single-device conflict demo](backend/README.md#conflict-demo) to try both paths.

The [two-client CI test](app/tool/server_sync_test.dart) uses a disposable database.

### Appointment reservations

1. Start the [server demo](#sign-in-and-roles). As `leitung`, open **Termine** and choose a future date. The two site cards show the number of free half-hour slots from 08:00 to 18:00. Tapping a card changes the active site throughout the app.
2. Choose **Termin anlegen** in the calendar or **Termin planen** in a profile. **Vormerken** saves a local request. Only **Bestätigt** indicates a server-confirmed slot. Booking from a profile keeps that profile and site attached.
3. While offline the app shows local availability. Pending requests and cancellations survive a restart. After sign-in the app retries pending work for the sites granted to the account.
4. If the slot is taken (**Zeit bereits belegt**) or has passed (**Zeit verstrichen**), tap **Neue Zeit wählen**. The replacement keeps the title and profile. A pending cancellation releases its local slot once the server acknowledges it.

Bookings made without sync remain **Nur lokal**. For future appointments retained in older server demo files, use **Bestätigung anfragen** to request confirmation. Enable reminders again after confirmation. The weekly chart counts local and confirmed bookings.

The demo uses Nürnberg wall time. Set both test devices to **Europe/Berlin**. Reservation requests send the site, time slot, action and an opaque random ID. Other devices only see occupied slots. See the [two-desk booking demo](backend/README.md#appointment-demo).

### Key code excerpts

A receptionist in Nord opens a profile, books a slot and calls a ticket. What happens on the device, and which decisions belong to the server? Each excerpt below comes from the linked source. [A Dart script](tool/check_readme.dart) checks both translations against the source files on every pull request.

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

### Tests and benchmarks

| Question | Evidence |
|---|---|
| How long did development take? | [1 h 11 min 39 s to the merge of PR 7](benchmarks/HISTORY.md), including CI and waiting. Active work time is unknown. |
| How was team assignment evaluated? | [Local task inspired by Flutter Bench](benchmarks/TASK.md), with four functional checks and two code quality checks. [PR 8](https://github.com/jonasermert/medi-center-arbeitsprobe/pull/8) records the effect of formatting fixes. |
| How does the app handle 1,000 profiles? | [MediFlow Bench](benchmarks/README.md) times database operations and scrolling separately. The [scroll comparison](session-logs/2026-12-12-06.md#erster-scrollvergleich) covers both versions of the directory. Download the measurements from [GitHub Actions](https://github.com/jonasermert/medi-center-arbeitsprobe/actions/workflows/bench.yml). |

The [access tests](backend/tool/check_access.sh) check missing and expired sessions, sign-out and site restrictions against a live server. The [Flutter integration](app/tool/server_access_test.dart) covers reception and guest accounts.

The [Flutter workflow](.github/workflows/flutter.yml) checks the code, builds Android and iOS and runs the reception flow on Linux. With a connected device, run `flutter test integration_test/reception_test.dart` from `app/`. It uses a separate in-memory database. Notification delivery and scrolling still need comparison on physical devices.

### Architecture and roadmap

At a window width of 720 logical pixels the navigation bar moves to the left. The directory uses the **remaining width**. It shows the list and profile side by side when at least 640 logical pixels are available.

**Mobile navigation**

```mermaid
flowchart TD
  Login["Local demo or sign-in"] --> Access{"Access"}
  Access -->|Server guest| Counts["Anonymous ticket counts"]
  Access -->|Staff or local demo| Home["Practice dashboard"]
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
  Home -->|Staff account| Assistant["Practice assistant"]
  Assistant --> Docs["Handbook and sources"]
```

**Data flow.** Drift writes to the selected site's local file. The server demo synchronizes tickets, reserves time slots and serves the handbook. Dashed paths show proposed extensions.

```mermaid
flowchart TD
  UI["Flutter and Material UI"] --> Routes["GoRouter"]
  Routes --> State["Riverpod"]
  State --> Logic["Controllers and services"]
  Logic --> Local["Drift"]
  Local --> DB["SQLite per site"]
  Logic <--> Client["Tickets, reservations and questions"]
  Client <--> Server["Serverpod"]
  Server --> Auth["Check session and site"]
  Auth --> PG["PostgreSQL"]
  Server -.-> Cache["Redis"]
  Auth --> KB["Authorized passages"]
  KB --> AI["Optional local model"]
```

<details>
<summary>Offline queue synchronization</summary>

Only the latest local stage for each ticket is queued. Reception can choose between the local and remote stages when versions diverge.

```mermaid
flowchart TD
  Edit["Local edit"] --> Store["Save locally"]
  Store --> UI["Refresh screen"]
  Store --> Queue["Pending changes"]
  Queue --> Online{"Server reachable?"}
  Online -->|No| Retry["Retry later"]
  Retry --> Queue
  Online -->|Yes| Fetch["Load server state"]
  Fetch --> Diff{"Different version?"}
  Diff -->|No| Send["Submit versioned stage"]
  Diff -->|Yes| Same{"Same stage?"}
  Same -->|Yes| Confirm["Mark synchronized"]
  Same -->|No| Review{"Choose a stage"}
  Send -->|409| Review
  Send -->|200| Confirm
  Review -->|Local| Queue
  Review -->|Server| Confirm
```

</details>

<details>
<summary>Appointment confirmation and conflicts</summary>

```mermaid
flowchart TD
  Pick["Select site and slot"] --> Save["Save pending request"]
  Save --> Send{"Server reachable?"}
  Send -->|No| Retry["Retry later"]
  Retry --> Send
  Send -->|Yes| Claim{"Slot still free?"}
  Claim -->|Yes| Confirm["Confirmed"]
  Claim -->|No| Conflict["Taken or expired"]
  Conflict -->|Replace| Pick
  Conflict -->|Discard| Remove["Remove request"]
  Save -->|Cancel| Cancel["Queue cancellation"]
  Confirm -->|Cancel| Cancel
  Cancel -->|Acknowledged| Released["Release slot"]
```

</details>

<details>
<summary>Practice assistant and source verification</summary>

```mermaid
flowchart TD
  Chat["Question from Flutter"] --> Access{"Account and site allowed?"}
  Access -->|No| Deny["Reject request"]
  Access -->|Yes| Scope["Filter handbook by role and site"]
  Scope --> Search["Compare word vectors"]
  Search --> Match{"Evidence available?"}
  Match -->|No| Stop["No matching evidence"]
  Match -->|Yes| Enabled{"Local model enabled?"}
  Enabled -->|No| Extract["Original extracts"]
  Enabled -->|Yes| Model["Compose answer from evidence"]
  Model --> Check{"Every sentence has a unique source?"}
  Check -->|No or unavailable| Extract
  Check -->|Yes| Answer["Verified sentences"]
  Extract --> Cite["Expand source passages"]
  Answer --> Cite
```

</details>

### Agents and documentation

The [session logs](session-logs/) contain sanitized summaries of assignments, decisions and outstanding checks. [Session 10](session-logs/2026-12-12-10.md) covers the local model test and source verification. [Session 09](session-logs/2026-12-12-09.md) documents sign-in, access checks and verification of code excerpts. [Session 07](session-logs/2026-12-12-07.md) covers offline ticket sync. [Session 08](session-logs/2026-12-12-08.md) documents the concurrent booking tests. [Session 04](session-logs/2026-12-12-04.md) illustrates parallel work with one coordinator and five specialist agents. The original plan describes 25 possible roles. Each session record identifies the actual participants.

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
