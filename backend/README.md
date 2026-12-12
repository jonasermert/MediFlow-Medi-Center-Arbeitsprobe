# Optional Serverpod demo

This local companion service demonstrates a read-only PostgreSQL aggregate through a Serverpod web route. It uses synthetic fixtures for two sites. The app still works entirely offline and never sends its local data here.

## Try it

Install Docker Compose v2, Bash, OpenSSL, curl and jq. Run the following from the repository root.

```sh
cd backend
bash tool/setup.sh
bash tool/smoke.sh
curl -fsS http://127.0.0.1:8082/api/summary | jq
docker compose down
```

The setup script creates a private, ignored .env file on first use and starts the two containers. The build runs Dart analysis. The smoke check waits for startup, verifies all counts and confirms that POST returns HTTP 405. A fresh database contains two waiting tickets in Mitte and one in Nord.

## Scope

- PostgreSQL runs in memory. Stopping the database discards all rows.
- Only the HTTP port is published on loopback. The app role can read the aggregate view and has no access to the underlying tickets.
- Serverpod handles GET requests. The Dart postgres driver queries the view directly. No generated client, authentication, synchronization or public deployment is configured.
- Do not use real information or expose the demo to a network.

[Serverpod web routes](https://docs.serverpod.dev/concepts/web-server/overview) · [Dart PostgreSQL driver](https://pub.dev/packages/postgres)
