# Local Serverpod queue

This optional service synchronizes three anonymous demo tickets at each of two fictional sites. Flutter continues to work offline. The debug flag in the [German guide](../README.md#wartezimmer-abgleichen) or [English guide](../README.md#queue-synchronization) enables the client. Guests only see their local copy.

## Start and stop

Install Docker Compose v2, Bash, OpenSSL, curl and jq. Run the following from the repository root.

```sh
cd backend
bash tool/setup.sh
bash tool/smoke.sh
curl -fsS http://127.0.0.1:8082/api/summary | jq
curl -fsS 'http://127.0.0.1:8082/api/queue?site=center' | jq
```

Setup generates a private, ignored environment file on first use. The existing `DEMO_READER_PASSWORD` setting supplies the credential for the restricted `queue_sync` database role. Keep this file and the database volume together. The role reads the fixture rows and aggregate view and can update only stage and version. The Docker build runs Dart analysis.

- `docker compose stop server` simulates an outage while PostgreSQL stays up. Use `docker compose start server` to reconnect.
- `docker compose down` stops both services. The named PostgreSQL volume retains the demo state across restarts. Earlier versions used disposable storage.
- On Android, remove the USB or emulator port mapping after testing with `adb reverse --remove tcp:8082`.

Only the web port binds to the host loopback address. This is a local HTTP demo with no user authentication or authorization at the API boundary. Only use synthetic fixtures. Do not expose it to a network.

## Protocol

| Request | Response |
|---|---|
| `GET /api/summary` | Synthetic counts for both sites. Other methods return 405. |
| `GET /api/queue?site=center` | The site and three tickets with code, stage and version. The other site is `north`. |
| `POST /api/queue` | JSON with exactly four fields as shown below. The server returns the resulting ticket, including its site. |

```json
{"site":"center","code":"A13","stage":"done","version":0}
```

The driver binds SQL parameters. PostgreSQL matches site, code and version in one conditional update. An accepted transition increments the version exactly once. Repeating an already applied stage returns the current row with HTTP 200. A conflicting stage with an outdated version returns HTTP 409 and the current row. A malformed payload returns 400. The route requires JSON with a known content length up to 512 bytes.

## Conflict demo

This walkthrough uses a fresh A13 ticket in Mitte. Run the terminal commands below from `backend/`. For a used database, first check that A13 is still waiting at version zero. You can also use another waiting ticket with its current version.

1. Connect the app as **Empfang** at **Nürnberg Mitte**. Wait for the first successful sync.
2. Run `docker compose stop server`. Call A13 once. Confirm that the app shows a pending change. Fully stop the app so it cannot retry during the next step.
3. Simulate a second desk completing the same ticket while the first device is offline.

```sh
docker compose start server
bash tool/smoke.sh
curl -fsS http://127.0.0.1:8082/api/queue \
  -H 'Content-Type: application/json' \
  --data '{"site":"center","code":"A13","stage":"done","version":0}' | jq
```

4. Relaunch the app with the same debug flag, role and site. The queue shows **Aufgerufen** locally and **Erledigt** on the server. **Server übernehmen** accepts the remote stage. **Lokal behalten** submits the local stage against version 1. A newer server edit can trigger another conflict.

## Verification

The read-only smoke script works on an existing demo. The [contract checks](tool/check_sync.sh) and the [two-client test](../app/tool/server_sync_test.dart) change the fixture data and run in order against a fresh database in [GitHub Actions](../.github/workflows/backend.yml). The contract test races two conditional writes, checks malformed requests, retries, site isolation and summary counts. Two independent Flutter containers then exchange changes through the real HTTP route and resolve a conflict.

[Serverpod web routes](https://docs.serverpod.dev/concepts/web-server/routing) · [Dart PostgreSQL driver](https://pub.dev/packages/postgres) · [Android port forwarding](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server)
