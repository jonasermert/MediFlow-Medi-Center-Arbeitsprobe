# MediFlow als privates Serverpaket

Das [Release v0.1.0](https://github.com/jonasermert/medi-center-arbeitsprobe/releases/tag/v0.1.0) enthält ein Backend-ZIP mit `START.md` und ein komprimiertes Docker-Image für Linux/AMD64. Diese Downloads funktionieren unabhängig von GitHub Actions. Auf einem Mac mit Apple Silicon baut das Setup aus dem ZIP den Server nativ.

Die [App](../manual.md#installation) und die [Server-Demo aus dem Quellcode](../manual.md#docker-und-docker-compose) funktionieren ohne GitHub Packages. Der Veröffentlichungsworkflow und das lokale Upload-Skript prüfen, ob das Repository privat ist. Sobald es öffentlich ist, bleibt der Upload über diese beiden Wege gesperrt.

## Ein Release in GitHub Packages bereitstellen

Ziel für v0.1.0 ist `ghcr.io/jonasermert/medi-center-arbeitsprobe-server:0.1.0`. Der [Workflow](../../.github/workflows/mediflow-package.yml) veröffentlicht ausschließlich auf manuellen Aufruf durch den Repository-Inhaber auf `main`.

1. In GitHub unter **Actions → MediFlow-Server veröffentlichen → Run workflow** den Branch `main` wählen.
2. Als Tag ein bereits veröffentlichtes Release wie `v0.1.0` eintragen. Das [Skript](../../tool/publish-server.sh) prüft Repository, Paketzuordnung und App-Version. Es lädt den Quellcode für den Commit des Tags. Die Build-Dateien stammen aus dessen Ordner `backend/`.
3. Nach dem Lauf unter **Packages** die Verknüpfung zum Repository, die Sichtbarkeit **Private** und beide Plattformen prüfen. Bereits veröffentlichte Versionen bleiben erhalten. Für Änderungen eine neue Version verwenden.

## Lokal mit Docker Desktop veröffentlichen

Bei fehlender Runner-Kapazität kann der Inhaber dasselbe Skript aus dem Projektstamm ausführen. Voraussetzung sind eine für das private Repository und die Paketabfrage angemeldete GitHub CLI, eine Docker-Anmeldung bei `ghcr.io` mit Schreibrecht für das Paket und ein Buildx-Builder für Linux/AMD64 und Linux/ARM64. [GitHub dokumentiert die Anmeldung bei der Container Registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry). Zugangsdaten bleiben außerhalb des Projekts.

```bash
docker buildx inspect --bootstrap
bash tool/publish-server.sh v0.1.0
```

Der zweite Befehl veröffentlicht das Image. Die Versionsnummer enthält keinen Flutter-Buildzähler. Das Image trägt Quell-URL, Commit und Version als OCI-Labels.

## Privates Image verwenden

Nach erfolgreichem Upload und Anmeldung bei GHCR im Ordner `backend/` des passenden Release-Tags ausführen. Die temporäre Compose-Datei übernimmt Datenbank, Portbindung und Umgebungsvariablen aus dem Projekt.

```bash
(
  set -eu
  image=ghcr.io/jonasermert/medi-center-arbeitsprobe-server:0.1.0
  docker pull "$image"
  export COMPOSE_FILE
  COMPOSE_FILE=$(mktemp ./compose.package.XXXXXX)
  trap 'rm -f "$COMPOSE_FILE"' EXIT
  sed "s|^    build: \\.$|    image: $image|" compose.yaml > "$COMPOSE_FILE"
  docker compose config --no-interpolate --images | grep -Fx "$image"
  bash tool/setup.sh
  bash tool/checks/smoke.sh
)
```

Die Zugangsdaten entstehen beim lokalen Setup. Verwende ausschließlich fiktive Daten. Die [Backend-Anleitung](../../backend/README.md) beschreibt Anmeldung und Testfälle. Mit `docker compose down` lässt sich die Demo beenden.
