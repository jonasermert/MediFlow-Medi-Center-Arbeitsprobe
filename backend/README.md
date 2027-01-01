# Local Serverpod demo

This optional service synchronizes anonymous tickets and check-ins, reserves half-hour slots at two fictional practices and answers questions about their handbooks. Follow the [German guide](../docs/manual.md#anmeldung-und-rollen) or [English guide](../docs/manual.md#sign-in-and-roles) for the debug build. Use synthetic data only. The HTTP port is bound to the host loopback address. Keep it there.

## Start and stop

Install Docker Compose v2, Bash, OpenSSL, curl and jq. Run the following in a Bash shell from the repository root.

```sh
cd backend
bash tool/setup.sh
bash tool/checks/smoke.sh
source tool/support/session.sh
start_session leitung
session_request -fsS "$service/summary" | jq
session_request -fsS "$service/queue?site=center" | jq
end_session
```

Setup generates two ignored files. Keep `.env` with the PostgreSQL volume. Its `DEMO_READER_PASSWORD` authenticates the restricted database role `queue_sync`. The app starts with the four accounts in `.env.accounts`. Setup generates a random password per account on first use and reuses the file on subsequent runs. Do not copy passwords or bearer tokens into logs. The [shell helper](tool/support/session.sh) reads a selected password from the file and keeps the token in the current shell until `end_session`.

The script applies the [reservation migration](db/002-reservations.sql) and [account migration](db/003-accounts.sql) to new and existing volumes. Passwords enter PostgreSQL through a temporary table. The account table stores bcrypt hashes. The [management migration](db/004-account-management.sql) adds active state and a revision. The [visit migration](db/005-visits.sql) stores check-ins separately from the three example tickets per site. Setup seeds missing accounts only. It never resets edited roles, sites, passwords or deactivations. Keep the original credentials file for the lifetime of the database. The Docker build runs Dart analysis.

- `docker compose stop server` simulates an outage while PostgreSQL stays up. Use `docker compose start server` to reconnect.
- `docker compose --profile ai down` stops the server, database and optional model service. The named PostgreSQL volume retains the demo state across restarts.
- On Android, remove the USB or emulator port mapping after testing with `adb reverse --remove tcp:8082`.

## Sessions and permissions

| Request | Behaviour |
|---|---|
| `POST /api/login` | Accepts a JSON object with exactly `username` and `password`. Returns a token, username, role, allowed sites and `expiresAt` in Unix milliseconds. |
| `GET /api/accounts` | Managers only. Returns up to 20 public account records. Pass `after` with the last username when `more` is true. |
| `POST /api/accounts` | Managers only. Supply `username`, `role`, `scope` plus either `password` for creation or `active` and `revision` for an update. Conflicts return 409. |
| `GET /api/session` | Returns the current profile and deadline without the token. |
| `POST /api/logout` | Deletes the calling session. Other sessions of the same account remain usable. |

All application routes except login require an `Authorization: Bearer` header with the session token. The [Serverpod handler](bin/access.dart) looks up its SHA-256 hash and checks expiry on every request. Tokens contain 32 random bytes. The fixed lifetime is 30 minutes. A missing, revoked or expired session returns 401. A disallowed role or site returns 403.

A manager has scope `both`. Reception and guests have `center` or `north`. Account edits revoke the affected sessions in the same transaction. The current manager cannot edit their own account. Login checks active state under a row lock. To exercise the migration and reopening, run `bash tool/checks/check_accounts.sh` on a disposable stack with unmodified seed accounts. The [request checks](tool/checks/check_account_change.dart) also run without Docker.

Initial roles are as follows.

- `mitte` and `nord` may read and edit tickets and reservations at their own site.
- `leitung` may access both sites. Each write still specifies one site.
- `gast` may read totals for Mitte and manage its own session. The account has no ticket or reservation access.

The service is a development fixture with local HTTP, generated shared demo accounts and no production identity provider. See the [PostgreSQL cryptography reference](https://www.postgresql.org/docs/17/pgcrypto.html) and the [Serverpod authentication handler](https://pub.dev/documentation/serverpod/latest/serverpod/AuthenticationHandler.html).

## Local assistant

Use the default setup for document retrieval. To add local generation, run the following in `backend/`. Setup pulls the [Ollama image](https://docs.ollama.com/docker) and [Qwen2.5 1.5B](https://ollama.com/library/qwen2.5:1.5b) on first use. The Compose service has no published host port and disables cloud features. Model files stay in a named volume.

```sh
MEDIFLOW_AI=true bash tool/setup.sh
bash tool/checks/smoke.sh
source tool/support/session.sh
start_session mitte
session_request -fsS --max-time 45 -H 'Content-Type: application/json' \
  --data '{"site":"center","question":"Wann wird die Ausgangspost abgeholt?"}' \
  "$service/assistant" | jq
end_session
```

The [assistant route](bin/assistant_route.dart) accepts only `POST /api/assistant` with `site` and `question`. The JSON body may contain up to 1,024 bytes. The trimmed question must contain text and the input is limited to 240 UTF-16 code units. Invalid payloads return 400, oversized bodies 413 and non-JSON bodies 415. Guest and out-of-scope requests return 403. The assistant contract uses the existing bearer session.

| Mode | Result |
|---|---|
| `model` | Each returned quote is a complete sentence from one authorized section. |
| `search` | The default stack returns the full matching sections without starting a model. |
| `unavailable` | Generation timed out, failed or produced invalid evidence. The server returns the original matches. |
| `none` | No matching evidence. The source list is empty and the model is skipped. |

The JSON response names the active site and includes up to two sources. Each source supplies an ID, document title, section, revision, site scope, full sentence list and selected quotes. The Flutter view uses the full passage to make the answer reviewable. The model sees only the question and retrieved sections. It cannot access the app database or call tools. Enter fictional organizational questions only.

To return to retrieval only, run `bash tool/setup.sh` without the flag and stop the optional service with `docker compose --profile ai stop ollama`. To stop everything including the model, use `docker compose --profile ai down`. The named volumes remain available.

Follow the [editorial workflow](editorial/README.md) to draft, approve or retire a section. The image build verifies the published snapshot. Only the current approved versions are copied to the runtime image.

Run `dart tool/handbook/evaluate_handbook.dart` from this directory to evaluate the [German questions](tool/fixtures/handbook_de.json). Each positive group pins the only valid source and a required quote fragment. Negative groups require zero sources and zero generation calls. The four counts are reported separately in CI. Every section needs at least two phrasings. Review expected facts independently when content changes. The deterministic generator returns the retrieved sentences so this measures retrieval, isolation and citation, without sampling a model.

[Retrieval checks](tool/handbook/check_handbook.dart) run with `dart tool/handbook/check_handbook.dart`. The [HTTP checks](tool/checks/check_assistant.sh) run with `bash tool/checks/check_assistant.sh` on the default stack. On the model-enabled stack, `MEDIFLOW_AI=true bash tool/checks/check_assistant.sh` requires real generated answers for Mitte and Nord and checks the collection times against M-02 and N-02. The [dedicated workflow](../.github/workflows/assistant.yml) repeats this test, then stops the model and checks the fallback. See [structured outputs](https://docs.ollama.com/capabilities/structured-outputs) for the model response format.

## Ticket protocol

| Request | Response |
|---|---|
| `GET /api/summary` | Synthetic counts for the sites granted to this account. Other methods return 405. |
| `GET /api/queue?site=center` | The site and three tickets with code, stage and version. The other site is `north`. |
| `POST /api/queue` | JSON with exactly four fields as shown below. The server returns the resulting ticket, including its site. |

```json
{"site":"center","code":"A13","stage":"done","version":0}
```

The driver binds SQL parameters. PostgreSQL matches site, code and version in one conditional update. An accepted transition increments the version exactly once. Repeating an already applied stage returns the current row with HTTP 200. A conflicting stage with an outdated version returns HTTP 409 and the current row. A malformed payload returns 400. The route requires JSON with a known content length up to 512 bytes.

## Conflict demo

This walkthrough uses a fresh A13 ticket in Mitte. Run the terminal commands below from `backend/`. For a used database, first check that A13 is still waiting at version zero. You can also use another waiting ticket with its current version.

1. Sign in to the app with `mitte`. Wait for the first successful sync.
2. Run `docker compose stop server`. Call A13 once. Confirm that the app shows a pending change. Fully stop the app so it cannot retry during the next step.
3. Simulate a second desk completing the same ticket while the first device is offline.

```sh
docker compose start server
bash tool/checks/smoke.sh
source tool/support/session.sh
start_session mitte
session_request -fsS "$service/queue" \
  -H 'Content-Type: application/json' \
  --data '{"site":"center","code":"A13","stage":"done","version":0}' | jq
end_session
```

4. Relaunch the app with the same debug flag and sign in again as `mitte`. The queue shows **Aufgerufen** locally and **Erledigt** on the server. **Server übernehmen** accepts the remote stage. **Lokal behalten** submits the local stage against version 1. A newer server edit can trigger another conflict.

## Check-in protocol

The [visits route](bin/visits_route.dart) shares the waiting room between signed-in staff at the same site. The three example tickets in `/api/queue` and their totals in `/api/summary` are separate. Patient and appointment IDs, names and handover notes stay on the device.

| Request | Behaviour |
|---|---|
| `GET /api/visits?site=center` | Returns up to 12 visits ordered by ID. If the page is full, pass its last ID as `after` to read the next page. |
| `POST /api/visits` | Send `site`, `id`, `arrived`, `area`, `stage`, `priority`, `calls` and `revision`. A new visit starts at revision 0. The first successful insert returns revision 1. |

When two desks edit the same revision, a conflicting write returns HTTP 409 with the current row. The [Flutter client](../app/lib/data/visits/visit_sync.dart) keeps the local conflict until the user accepts the server state. The [HTTP checks](tool/checks/check_visits.sh) repeat the migration and read the visit again. The [two-client test](../app/test/server/server_visits_scenario.dart) checks conflict resolution. Run these checks only on a disposable demo database.

## Appointment protocol

Both sites use half-hour slots from 08:00 through 17:30 in Europe/Berlin. Each site has one resource. The server checks the session, site, date, grid, request shape and clock.

| Request | Result |
|---|---|
| `GET /api/reservations?day=YYYY-MM-DD` | Occupied slots at authorized sites for the requested day. The response omits request IDs and all device details. |
| `POST /api/reservations` | Send a JSON object with `action` (reserve or cancel), a 32-character lowercase hexadecimal `id`, `site` (center or north) and `slot` in YYYY-MM-DDTHH:mm format. |
| 200 | The request is confirmed or cancelled. A repeated request returns its recorded outcome. |
| 409 | The slot was taken or had already passed. Choose a future slot and a new ID. |
| 422 | This ID belongs to another site or time. The server leaves the original request unchanged. |

A partial unique index on site and slot admits one confirmed row. Cancelled and rejected requests remain in the demo database to handle late retries. A cancellation arriving before the original reservation prevents that request from being confirmed later. Treat request IDs as private. Resetting the device loses the ability to cancel its existing reservations through the app.

## Appointment demo

Use two separate app installations with sync enabled and a shared local server. An iOS simulator and a USB-connected Android device work with the same host. The devices can use different time zones. Read both calendars in Europe/Berlin. Follow the [mobile setup](../docs/manual.md#sign-in-and-roles).

1. Sign in with `mitte` on both devices. Select tomorrow in **Termine**.
2. Run `docker compose stop server` from `backend/`. Choose **Termin anlegen** and save the same free time on both devices. Each device should show **Vorgemerkt**.
3. Run `docker compose start server`. Refresh both calendars or wait for the next retry. One device should show **Bestätigt**, the other **Zeit bereits belegt**. The same time remains available in Nord if it was previously free.
4. Choose **Neue Zeit wählen** on the second device. Confirm that the title and any local profile assignment are retained. Cancel the first device's reservation and refresh the second calendar to check the released slot.

[The SQL contract test](tool/checks/check_reservations.sh) races two writers and checks replay, cancellation ordering, malformed requests and same-time availability across sites. The [Flutter integration test](../app/test/server/server_reservations_scenario.dart) uses two device databases and real Serverpod calls. Both tests write synthetic rows in the disposable CI database.

## Verification

The smoke script opens and closes one session without changing tickets or reservations. Run [access checks](tool/checks/check_access.sh) only against the disposable CI database. They expire a guest session and use fixtures from the reservation tests. The [mobile access test](../app/test/server/server_access_scenario.dart) checks sign-out, site restrictions and guest access. The [contract checks](tool/checks/check_sync.sh) and the [two-client test](../app/test/server/server_sync_scenario.dart) change the fixture data and run in order against a fresh database in [GitHub Actions](../.github/workflows/backend.yml). The contract test races two conditional writes, checks malformed requests, retries, site isolation and summary counts. Two independent Flutter containers then exchange changes through the real HTTP route and resolve a conflict.

[Serverpod web routes](https://docs.serverpod.dev/concepts/web-server/routing) · [Dart PostgreSQL driver](https://pub.dev/packages/postgres) · [Android port forwarding](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server)
