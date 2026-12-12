#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -e .env ]]; then
  umask 077
  admin=$(openssl rand -hex 32)
  reader=$(openssl rand -hex 32)
  set -o noclobber
  printf 'DEMO_ADMIN_PASSWORD=%s\nDEMO_READER_PASSWORD=%s\n' "$admin" "$reader" > .env
fi
docker compose up --detach --wait db
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow < db/002-reservations.sql
docker compose up --build --detach server
