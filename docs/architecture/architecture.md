# Mobile practice workspace

The dashboard and both lists read the same Riverpod providers. GoRouter owns the active route. The shell switches between bottom navigation and a rail at 720 logical pixels. The selected route survives a width change.

## Guided presentation

The [presentation](../../app/lib/features/presentation/screen.dart) opens from either sign-in page as a temporary Flutter route. It has no credentials, server grant or route into the signed-in workspace. At 740 logical pixels of available width the instructions and interaction sit side by side. On narrow screens they scroll together above the navigation controls.

- [Each run](../../app/lib/features/presentation/run.dart) owns an independent Riverpod container. The initial session is a local reception role in Mitte. A parentless container uses the default per-site in-memory Drift stores, including their disposal callbacks. The application’s file overrides stay outside this scope. Changing stations preserves the stores. A confirmed reset replaces the keyed tour subtree, disposes the old container and returns to the first station. Leaving the route also disposes the container.
- [Queue, bookings and assignments](../../app/lib/features/presentation/cases.dart) reuse the regular controllers and database writes. Ticket synchronization is disabled. A local implementation of `ReservationApi` returns a conflict at 09:00 tomorrow and confirms the 09:30 retry. The normal worker consumes the requests. Cross-device contention is tested separately against PostgreSQL.
- [The handbook and measurements](../../app/lib/features/presentation/evidence.dart) use two prepared synthetic passages and historical benchmark samples. Neither a model nor a benchmark starts during the presentation. The [widget tests](../../app/test/presentation/presentation_test.dart) compare both passages with the reviewed handbook, check that the host data survives a reset and exercise compact and wide layouts. The [integration test](../../app/integration_test/reception_test.dart) takes a booking from conflict to confirmation, resets the run and returns to sign-in.

## Account and site boundaries

In the default standalone build the role picker is a UI demonstration. The server build requires debug mode and `MEDIFLOW_SYNC=true`. These modes use different SQLite files and reminder keys. The connected build keeps the original files from the previous release, including outstanding reservations and their cancellation IDs. The standalone demo starts with a fresh dataset. Local data belongs to a site and is shared by staff with access to that site on the same device. The SQLite files are unencrypted.

1. [Sign-in](../../app/lib/features/auth/server_login.dart) submits only a username and password. The [authentication handler](../../backend/bin/access.dart) uses a PostgreSQL session row and an account join to build a Serverpod `AuthenticationInfo`. Expiry, role and site come from the server. Login and session responses carry `Cache-Control: no-store`.
2. Each [protected route](../../backend/bin/access.dart) rejects invalid sessions and checks the role. Queue reads and writes and reservation writes also check the requested site. Summary and availability queries filter by the account's site in SQL. The [account setup](../../backend/db/003-accounts.sql) binds reception and guest accounts to one site. The manager can access both.
3. The [session controller](../../app/lib/data/auth/session.dart) keeps a token in memory and starts a timer for the server deadline. A site change preserves that grant. Server guests enter a [separate view](../../app/lib/features/dashboard/guest_summary.dart) with three anonymous totals and no practice router. The local demo retains its read-only guest walkthrough.
4. Sign-out immediately clears the app session and attempts server revocation. An offline sign-out cannot contact the server. The server session then expires at its original deadline. A restart always requires sign-in. On resume the app checks the deadline and asks the service for the current profile. During an outage, offline edits are possible until the deadline. The server remains authoritative when requests resume.
5. The [HTTP connection](../../app/lib/data/sync/demo_http.dart) ends local access on 401 or 403. Old callbacks cannot close a newer session. Only sites granted to the current account participate in availability and reservation retries. A pending Mitte cancellation stays on disk while the Nord desk is signed in.

Use the [role matrix](../manual.md#sign-in-and-roles) for a manual check. [Flutter tests](../../app/test/auth/session_test.dart) exercise expiry, invalid site grants, scoped retries and the small-screen form. [Server tests](../../backend/tool/checks/check_access.sh) use actual HTTP requests, including attempts to submit a role during sign-in. The [server guide](../../backend/README.md#sessions-and-permissions) describes the local-only deployment.

## Practice assistant

A signed-in staff member opens the [assistant](../../app/lib/features/assistant/screen.dart) from the dashboard. The standalone role picker and the guest view have no assistant entry. [Riverpod](../../app/lib/features/assistant/controller.dart) keeps up to six turns in memory. Clearing the view, switching sites or ending the session invalidates pending responses. Leaving the view disposes the provider. A new request carries one question and the active site, without the displayed history, local records or a client-selected role.

1. The [web route](../../backend/bin/assistant_route.dart) checks the authenticated account and site. A manager can choose either site, with only the active site used for this question. The [handbook](../../backend/knowledge/handbook.json) contains synthetic administrative text. Each section has a stable ID, revision, scope, topic terms and complete sentences. The monthly report is restricted to managers.
2. [Retrieval](../../backend/bin/handbook.dart) filters the corpus before ranking. It normalizes German umlauts, removes common query words and compares sparse binary TF–IDF vectors by cosine similarity. A topic term or curated synonym must match. Scores below 0.075 are discarded. At most two sections pass through. Explicit references to the other site yield no result. There is no vector database or remote embedding service.
3. The [Ollama client](../../backend/bin/ollama.dart) runs only when enabled and evidence exists. It asks a local model for an ordered JSON array of complete sentences with an enumeration derived from the retrieved passages. The server accepts at most four distinct sentences, checks each against exactly one source and requires the highest-ranked section to be represented. Only the server attaches source metadata. This is extractive retrieval-augmented generation.
4. The local model call times out after 35 seconds. The mobile assistant allows 42 seconds while existing queue requests retain their five-second timeout. Before releasing the response, Serverpod rechecks the session ID, expiry, role and site grant in PostgreSQL to account for changes during inference. Failed generation yields marked original extracts. An unreachable application server produces a retry action. The [mobile parser](../../app/lib/data/assistant/assistant_api.dart) rejects an unexpected site, duplicate source identifiers, unsupported quotes or an invalid evidence count.

**Limits.** Verbatim attribution verifies wording. A retrieved sentence can still be incomplete or irrelevant. The small German vocabulary misses unfamiliar paraphrases, and the examples cover fictional office processes only. Each question is independent. The demo has no medical knowledge base, conversation archive, document uploader or tool execution. See the [mobile test](../../app/test/assistant/assistant_test.dart), [server integration](../../app/test/server/server_assistant_scenario.dart) and [model setup](../../backend/README.md#local-assistant).

## Storage

The Flutter entry point uses Drift to open separate SQLite files per site and demo mode in the application support directory. Tests use an in-memory database or a disposable file. Schema v1 seeds fictional aliases and anonymous tickets once. The two tables are deliberately independent. No patient name appears in the queue.

Profile changes use bound SQL parameters and invalidate the list provider. Ticket updates commit before the controller publishes a new immutable snapshot. The controller serializes interaction by ignoring further taps while writing. Undo restores one previous stage in the current session.

## Review checklist

- Check waiting → called → completed. A completed ticket has no action. Undo once and restart to verify persistence.
- Try a whitespace-only alias, duplicate names, search with mixed case, cancel deletion, then confirm it. IDs distinguish duplicates.
- Verify navigation on a narrow phone and a wide foldable in light and dark mode. Check large text and keyboard overlap on hardware.
- Before any future schema change, add an upgrade path and test against an existing database. Never import real patient data.

## Version 2 · site workspaces

Mitte retains the original database filename. Nord opens a separate database. A migration adds tasks and appointments to existing files. The session selects one database. Logout clears the role. The standalone demo uses a role picker. The connected build requires a server session.

The original half-hour calendar has evolved. [Practice time](booking-time.md) controls all date boundaries in Europe/Berlin. Local bookings support staff resources, double slots and series. Server reservations retain a single resource per site and 30-minute slots.

Review the demo in both roles. Create a booking and a task, switch sites, then return to verify isolation. Reopen the app to verify that the role must be selected again.

## Version 3 · team and booking links

Each local database now owns a staff directory. Optional foreign keys link tasks to staff and bookings to profiles. Deleting a linked person clears the reference without removing a task or booking. The history contains bookings whose 30-minute slots ended. Cancelled bookings are removed.

A local reminder is opt-in. The platform channel receives a site and appointment identifier plus a timestamp. Notifications omit titles and aliases. The device may delay delivery. At this release, Android inexact alarms were not restored after reboot; see Version 12 for current recovery behavior. Logging out does not clear scheduled reminders. Test permission denial, cancellation and delivery on a physical device.

The separate Docker stack originally served read-only totals. Version 4 adds the optional queue protocol described below.

## Adaptive directory and booking

The [directory workspace](../../app/lib/features/patients/screen.dart) keeps the query and selected profile ID above the layout switch. At 640 logical pixels of content width, the directory and profile share a row. A narrower view shows the selected profile until the user goes back. Changing sites replaces the workspace so an ID from one database cannot select an unrelated profile in the other.

A name search ignores case. A leading `#` requests an exact numeric ID. Rows have a fixed extent at standard text sizes and use their intrinsic content height for large text. The [directory tests](../../app/test/patients/directory_test.dart) cover duplicate names, resizing, booking, deletion, guest access and site changes.

The calendar and profile share a [booking dialog](../../app/lib/features/appointments/booking.dart). The profile entry point fixes the patient ID. The calendar keeps assignment optional. The dialog excludes occupied slots, and the database uniqueness constraint handles conflicting writes. No schema change is required.

## Version 4 · offline queue synchronization

The debug build opts in via `MEDIFLOW_SYNC=true`. The client talks to a loopback-only [Serverpod route](../../backend/bin/queue_route.dart). The API transfers site, ticket code, stage and version. The site in the URL or body selects one of two synthetic queues. The server verifies access to that site for every request.

### Local writes and recovery

[Practice](../../app/lib/data/practice.dart) migrates existing files transactionally. A change to a seeded ticket sets its pending flag in the same SQL statement as the local stage. The row represents the latest desired state, so several offline edits coalesce. Each ticket also stores its last accepted version and, when needed, the conflicting server stage and version. A restart can reconstruct the work from SQLite. This is a state synchronizer and provides no audit history of intermediate actions.

Each site has its own file. Both sites start with the same mobile seed at version zero. The server fixture for A13 in Nord is already complete at version one. A clean client pulls this difference. A device with a competing local edit presents it for review.

### A sync cycle

1. [QueueSync](../../app/lib/features/waiting_room/sync.dart) starts one cycle per active staff session. A local change schedules a cycle after 250 ms. Successful cycles poll again after 20 seconds. An edit during an upload schedules a follow-up cycle.
2. The [HTTP client](../../app/lib/data/sync/ticket_api.dart) checks the site, ticket set, valid stages and response size. Each request has a five-second timeout. The [store](../../app/lib/data/sync/ticket_store.dart) re-reads local rows inside a transaction when applying a response. Clean rows adopt remote state. Matching stages clear pending work, including a write whose acknowledgement was lost.
3. Divergent pending edits with an outdated version preserve both stages. For other pending rows, PostgreSQL compares the version during the update. A simultaneous competing write returns the current row with HTTP 409. An undo during an upload remains pending against the acknowledged version.
4. The user can accept the remote version or keep the local stage. Both actions verify the conflict shown on screen. Keeping the local stage rebases it on the displayed revision. A newer server edit can require another decision.
5. The worker retries failures after 2, 4, 8, 16, 32 and then 60 seconds. A manual retry is available. The schedule runs while the app can execute Dart code. Closing the app leaves pending rows on disk. A site change or logout cancels the timer and invalidates outstanding callbacks. A request already delivered to the server may still commit. The next pull reconciles its result.

### Review

The [widget and storage tests](../../app/test/waiting_room/queue_sync_test.dart) cover an upgrade, reopening, stale replies, undo, retries, guest access and conflict decisions. The [two-client check](../../app/test/server/server_sync_scenario.dart) reopens a second device database and uses the same debug flag as the mobile app against a disposable Serverpod stack. See the [local demonstration](../../backend/README.md#conflict-demo) for manual verification. Notification delivery remains device-local. Version 5 adds server arbitration for reservations.

## Version 5 · reserving appointments

The calendar shows available half-hours for the sites granted to the signed-in account. Choosing a site changes the active session before a booking is created. The profile entry point always uses its current site. Titles and patient IDs stay in the site's SQLite file. The server sees a request ID, the site, the local start time and a reserve or cancel action. Other devices receive only occupied times by site when they request the selected day.

### Storage and transfer

- The [migration](../../app/lib/data/practice.dart) adds a state, a unique request ID and the original requested time. Existing bookings keep their IDs, titles and profile links. They stay local until the user explicitly requests confirmation.
- The [local store](../../app/lib/data/appointments/reservation_store.dart) saves a new pending request with a 128-bit random ID in the booking insert. Local conflict checks account for staff and duration. The wire time is fixed when the request is created and reused for cancellation. Both sites use Europe/Berlin wall time. Calendar fields from the date picker are interpreted in that zone regardless of the device zone.
- The [worker](../../app/lib/data/appointments/reservation_sync.dart) scans the authorized files on startup and after edits. Only the manager may scan both sites in server mode. It retries failures after 2, 4, 8, 16, 32 and then 60 seconds. Guest access and logout stop the worker. Requests already sent can still complete on the server. Retrying the same ID recovers the result.
- The calendar merges locally occupied starts with the [server availability](../../backend/bin/reservations_route.dart) for each day, refreshing every 30 seconds while the view is active. The server can become unavailable between reading and booking. Until the write succeeds a request is provisional.

### Booking states

| Local state | Effect |
|---|---|
| Local | A device-only appointment. Future appointments can request server confirmation. |
| Pending | The latest request survives an app restart. Reminders stay disabled. |
| Confirmed | The server has reserved the slot. The local device can schedule a reminder. |
| Conflict or expired | The desk can remove the request or choose a replacement time. The local title and profile remain attached. A replacement gets a fresh request ID. |
| Cancelling | The local reminder is removed. The client keeps the slot until the cancellation is acknowledged. |

The dashboard chart counts only local and confirmed appointments. The [PostgreSQL migration](../../backend/db/002-reservations.sql) adds a partial unique index on site and slot for confirmed requests. It also runs against existing volumes. A cancelled request stays recorded even when the cancellation arrived before the original write. A delayed response can only modify a local row with its original request ID and expected state.

### Verification

The [Dart tests](../../app/test/appointments/reservations_test.dart) cover migration, reopening, guest permissions, reconnecting, moving a conflicting appointment and cancellation. The [HTTP checks](../../backend/tool/checks/check_reservations.sh) race two writes and exercise cancellations before and after a claim. A [two-client Flutter test](../../app/test/server/server_reservations_scenario.dart) checks the real Serverpod response, replacement and release of the original slot. Use the [manual scenario](../../backend/README.md#appointment-demo) to repeat the workflow on mobile devices.

## Version 6 · Synchronisierungsübersicht

Die Praxisübersicht öffnet eine eigene Statusseite für Wartelisten- und Terminabgleich. Ticketstatus und Konflikte beziehen sich auf den aktiven Standort. Termin-Anfragen und Absagen werden über alle für das Konto freigegebenen Standorte gezählt. Profil- und Termintitel bleiben lokal; die Statusseite ist für Gäste gesperrt.

Die Drift-Migration 6 ergänzt pro Standortdatei `sync_receipts`. Sie speichert für Ticket- und Reservierungsabgleich jeweils den Zeitpunkt der letzten erfolgreich abgeschlossenen Übertragung. Die lokale Reservierungsantwort und ihr Zeitstempel werden in derselben SQLite-Transaktion angewendet. Der Zeitstempel bleibt über App-Neustarts erhalten; ausstehende Änderungen bleiben wie bisher in ihren jeweiligen Fachtabellen gespeichert.

## Version 7 · Mitarbeitendenkalender in der lokalen Demo

Neue lokale Demo-Termine können einer Person aus dem Team zugeordnet werden. Dieselbe Person kann in einem halbstündigen Zeitfenster nur einen Termin haben; unterschiedliche Personen dürfen parallel gebucht werden. Nicht zugeordnete Alttermine blockieren weiterhin das Zeitfenster für alle. Die Profil- und Kalenderansicht zeigen die Zuordnung; beim Löschen einer Person bleibt der Termin erhalten und wird wieder nicht zugeordnet.

Die transaktionale Drift-Migration 7 baut die Termintabelle um, erhält IDs, Profile, Status und Reservierungsanfragen und ergänzt `staff_id` als nullable Fremdschlüssel mit `ON DELETE SET NULL`. Ein partieller eindeutiger Index schützt die Kombination aus Zeit und Person. Die Ressourcenzuordnung gilt ausschließlich für die lokale Demo: Der Serverbetrieb behält seine standortweite Verfügbarkeits- und Reservierungslogik. Die Teamkalender-Karten behaupten in der lokalen Demo deshalb keine globale Zahl freier Zeiten.

Der Regressionstest migriert eine v6-Datei, schließt und öffnet sie erneut, prüft erhaltene Anfragen, parallele Buchungen verschiedener Personen sowie Konflikte mit derselben Person und nicht zugeordneten Terminen. Der Widgettest prüft, dass die Personenauswahl die angebotenen Zeiten aktualisiert und im Entwurf die Zuordnung speichert.

## Version 8 · Flexible Termindauer in der lokalen Demo

Der lokale Buchungsdialog bietet 30 oder 60 Minuten Dauer bei unverändertem 30-Minuten-Startzeitraster. Termine müssen innerhalb der Öffnungszeit 08:00–18:00 enden; deshalb ist für eine Stunde der letzte mögliche Start 17:00. Überschneidungen sind für dieselbe Person gesperrt. Verschiedene Personen dürfen parallel arbeiten. Ein nicht zugeordneter Alttermin blockiert weiterhin jede Person. Vorhandene Termine erhalten bei der Migration eine Dauer von 30 Minuten.

Die Drift-Migration 8 ergänzt `duration_minutes` mit Standardwert 30 und beschränkt die Werte auf 30 oder 60. SQLite-Trigger schützen Einfügen und Verschieben vor überlappenden Terminen, auch wenn ein Aufruf die UI-seitige Prüfung umgeht. Der lokale Store prüft dieselben Intervall- und Ressourcenregeln; synchronisierte Serverreservierungen bleiben auf 30 Minuten und dem bestehenden standortweiten Raster.

Der Regressionstest migriert eine v7-Datei und prüft nach erneutem Öffnen den Standardwert, parallele und angrenzende Zeitfenster, Konflikte bei überlappenden Intervallen, die Datenbank-Trigger und die Öffnungszeitgrenze. Der Widgettest prüft die Dauerwahl, das Filtern kollidierender Startzeiten und die Übernahme von Dauer und Person in den Buchungsentwurf.

## Version 9 · Wöchentliche Terminserien in der lokalen Demo

Der lokale Buchungsdialog kann eine Serie aus 2 bis 12 Terminen anlegen; die Anzahl enthält den ersten Termin. Wiederholungen behalten Wochentag und Ortszeit auch über Sommerzeitwechsel hinweg. Eine einzelne Wiederholung lässt sich als Ausnahme verschieben oder absagen. Serienänderungen gelten wahlweise für die ausgewählte Wiederholung und alle danach, oder für sämtliche noch zukünftigen Wiederholungen. Dabei dient der ausgewählte Termin als Wochenanker; bereits vergangene Termine bleiben unverändert. Kann eine Serienänderung einen Konflikt nicht für alle betroffenen Termine vermeiden, wird die gesamte Änderung verworfen. Eine Änderung, die eine noch zukünftige Wiederholung in die Vergangenheit verschieben würde, wird ebenfalls abgelehnt.

Die transaktionale Drift-Migration 9 ergänzt `series_id`, `series_index` und `series_count` sowie einen partiellen eindeutigen Index für die Position innerhalb einer Serie. Einzeln abgesagte Wiederholungen bleiben als Lücke sichtbar; die gespeicherte Gesamtzahl und ursprünglichen Positionsnummern ändern sich nicht. Die Wochenberechnung verwendet lokale Kalenderkomponenten statt einer festen Dauer von sieben mal 24 Stunden. Serien bleiben vollständig lokal: Die Server-API und ihre standortweiten Einzelreservierungen werden nicht verändert.

Die Tests migrieren und öffnen eine v8-Datei erneut, decken Seriengrößen, Konflikt-Rollback ohne Teilbuchungen, Änderungen ab einer Wiederholung, Einzelabsagen, den Dialog und Berliner Sommerzeitwochen ab. Der Kalender zeigt Serienpositionen an und bietet die drei Absage- und Änderungsbereiche an.

## Version 10 · Lokale Termin-Warteliste

Die lokale Demo speichert Wartelistenanfragen mit Demoprofil, Datumsbereich, Zeitfenster, Dauer und optionalem Mitarbeitendenwunsch in Drift. Nach einer lokalen Absage wird jeweils die älteste passende Anfrage ausgewählt. Ein Angebot wird als eigener `offered`-Termin in derselben Tabelle gehalten und blockiert damit konkurrierende Buchungen, erscheint aber nicht als bestätigter Termin. Erst die ausdrückliche Annahme wandelt ihn in einen lokalen Termin um. Ablehnung, Entfernung des Profils oder Ablauf geben den Platz für die nächste passende Anfrage frei.

Ein Angebot läuft nach höchstens 24 Stunden oder zum Terminbeginn ab. Ein gespeicherter Zeitstempel allein löst keinen Hintergrundalarm aus: Der Kalender prüft aktive Angebote beim Öffnen und mindestens jede Minute, solange er sichtbar ist. Die Funktion ist nur lokal; Serverreservierungen, Synchronisierungsprotokoll und externe Benachrichtigungen bleiben unverändert. Die transaktionale Migration 10 ergänzt die Wartelistentabelle, den Angebotsverweis und den Ablaufzeitpunkt. Gebundene SQL-Parameter schützen die Matching- und Zustandsabfragen.

Die Reservierungstests prüfen Migration und Wiederöffnung einer v9-Datei, FIFO-Reihenfolge mit Datums-, Uhrzeit-, Dauer- und Mitarbeitendenfiltern, Slot-Sperre, Annahme, Ablehnung und Ablauf mit Weitergabe. Ein Widgettest führt ein Angebot im lokalen Kalender bis zur ausdrücklichen Annahme durch.

## Version 11 · Ablaufstatus und Terminverlauf in der lokalen Demo

Der operative Ablaufstatus ist unabhängig vom Buchungsstatus. Lokale Termine erhalten standardmäßig `scheduled` und können auf `arrived`, `in_progress` und `completed` gesetzt werden. Auch Korrekturen auf einen vorherigen Stand sind möglich; jeder tatsächliche Wechsel wird als eigener Datensatz mit vorherigem und neuem Status, Zeitpunkt und aktiver Demo-Rolle gespeichert. Eine Auswahl des bereits aktiven Status erzeugt keinen zusätzlichen Verlaufseintrag.

Die Flutter-Oberfläche bietet Statusänderung und Verlauf im lokalen Kalender; die Profilansicht zeigt den aktuellen Ablaufstatus und öffnet denselben Verlauf. Der Servermodus erhält keine neuen Statusoperationen oder Synchronisierung. Die Demo-Rolle (`Empfang` oder `Praxisleitung`) ist kein eindeutiger Benutzer und darf nicht als personenbezogener Auditnachweis verstanden werden. Drift-Schema 11 ergänzt den Status mit einem sicheren Migrationsstandard für vorhandene Termine sowie eine separate Verlaufstabelle. Der Migrationstest öffnet und liest eine bestehende Datenbank nach dem Upgrade erneut.

## Version 12 · Wiederherstellung lokaler Erinnerungen

Android speichert für geplante Erinnerungen ausschließlich den geräteinternen Schlüssel und den Zeitpunkt, nicht Titel oder Profil. Ein Boot-Empfänger plant nach `BOOT_COMPLETED` noch zukünftige Erinnerungen erneut; abgelaufene Einträge werden entfernt. Absagen löschen Alarm und gespeicherten Zeitpunkt. Berechtigungs- und bekannte Planungs- oder Zustellfehler bleiben lokal sichtbar. Android verwendet weiterhin ungenaue Alarme, die sich verzögern können.

Der native Kanal fragt Berechtigung und Planungsstatus ab. iOS liest Berechtigung und ausstehende Requests aus `UNUserNotificationCenter`. Die Flutter-Glocke zeigt den Status und aktualisiert ihn, wenn die App wieder aktiv wird. Die Plattform meldet keinen verlässlichen Zustellbeleg, wenn die Systembenachrichtigung tatsächlich angezeigt wurde. Der fokussierte Widgettest prüft blockierte Berechtigungen und die Statusaktualisierung bei App-Rückkehr; eine Geräteprüfung nach echtem Neustart sowie die Zustellung auf Android und iOS bleiben manuell zu prüfen. Drift-Schema und Serververhalten ändern sich nicht.

## Version 13 · Gemeinsames Jonas Theme

Die Flutter-App bezieht `jonas_theme` aus `jonasermert/Blog-App`, festgepinnt auf Commit `2ce90f66c9a9cb406c8fd1bdf929ad43785e3903`. Das Projekt verwendet `material_ui`, dessen `ThemeData`- und `ThemeExtension`-Typen nicht mit denen aus `package:flutter/material.dart` identisch sind. Deshalb übersetzt MediFlow die Farb- und Texttokens aus `AppTheme.light` und `AppTheme.dark` in sein eigenes zentrales ThemeData. Materialfarben, AppBar, Eingabefelder, Trennlinien und Schriftfamilie gelten für Demo-, Server- und Gastansichten sowie den Startfehlerbildschirm; `ThemeMode.system` folgt der Geräteeinstellung. Die bisherige flache Kartenansicht mit 20-Pixel-Rundung bleibt als MediFlow-spezifische Anpassung erhalten. Die `jonas_theme`-ThemeExtensions und eigenen `TwButton`-/`TwCard`-Widgets werden wegen der inkompatiblen Materialtypen nicht direkt verwendet; bestehende `material_ui`-Widgets erhalten die angepassten globalen Theme-Daten.

Das Theme-Paket setzt die Schriftfamilie `Inter`, liefert im Paket aber keine Schriftdatei. Ohne eine lokal registrierte Inter-Schrift verwendet Flutter den Plattform-Fallback. Der Widgettest prüft die Farbpalette beider Themevarianten, Schriftfamilie, Kartenstil und den Systemmodus.

## Schichtwechsel nach dem Check-in

Die Versionsnummern der SQLite-Datenbank sind unabhängig von den oben beschriebenen Ausbaustufen.

- **Drift 12** führt Besuche und zwei partielle eindeutige Indizes ein. Ein lokales Profil kann nur einen laufenden Besuch haben. Rücknahme und Nichterscheinen geben die Zuordnung zum Termin wieder frei. Die App verwendet die Berliner Praxiszeit bei der Auswahl des Tages. Die Wartezeit ergibt sich aus der Differenz zweier Zeitpunkte.
- **Serverpod** nimmt beim Besuchsabgleich keine Profil- oder Terminschlüssel entgegen. Das lokale Feld `version` schützt vor veralteten UI-Aktionen. `revision` gehört zum serverseitigen Vergleich beim Schreiben. Das Feld `dirty` kennzeichnet abgeglichene (0), ausstehende (1) und widersprüchliche (2) Änderungen. Ein Konflikt bleibt bis zur Übernahme des Serverstands sichtbar. Der Dublettenschutz für Profile gilt auf dem jeweiligen Gerät.
- **Drift 13** speichert Übergaben getrennt pro Standort in der lokalen Praxisdatenbank. Die Vorschau fasst Aufgaben, ausstehende Buchungsaktionen, laufende Besuche und Konflikte zusammen. Ein Abgleich vor dem Speichern verhindert veraltete Momentaufnahmen. Nur die Bestätigung kann einmalig ergänzt werden. Der Ablauf unterstützt den Schichtwechsel am gemeinsam genutzten Empfangsgerät. Ein Abgleich von Notizen oder Verlauf zwischen Geräten findet nicht statt.

Die Tests öffnen einen Bestand mit Schema 11 beziehungsweise 12, führen das Upgrade aus und prüfen nach erneutem Öffnen die erhaltenen Daten. Die Serverprüfung spielt die SQL-Migration für Besuche ein zweites Mal ein und liest den zuvor erfassten Eintrag.
