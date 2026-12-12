#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
if [[ ! -e .env ]]; then
  admin=$(openssl rand -hex 32)
  reader=$(openssl rand -hex 32)
  (set -o noclobber
   printf 'DEMO_ADMIN_PASSWORD=%s\nDEMO_READER_PASSWORD=%s\n' "$admin" "$reader" > .env)
fi

if [[ ! -e .env.accounts ]]; then
  (set -o noclobber
   for user in leitung mitte nord gast; do
     printf '%s=%s\n' "$user" "$(openssl rand -hex 10)"
   done > .env.accounts)
fi
chmod 600 .env.accounts
# Only pass the expected generated fields into psql's COPY stream.
if ! awk -F= 'NF!=2 || $1 !~ /^(leitung|mitte|nord|gast)$/ ||
  $2 !~ /^[0-9a-f]+$/ || length($2)!=20 || seen[$1]++ {bad=1}
  END {exit (bad || NR!=4)}' .env.accounts; then
  echo 'Check the four generated entries in backend/.env.accounts.' >&2
  exit 1
fi

docker compose up --detach --wait db
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow < db/002-reservations.sql
{
  cat <<'SQL'
BEGIN;
CREATE TEMP TABLE seed_passwords(username text PRIMARY KEY, secret text NOT NULL) ON COMMIT DROP;
\copy seed_passwords FROM STDIN WITH (FORMAT text, DELIMITER '=')
SQL
  cat .env.accounts
  printf '\\.\n'
  cat db/003-accounts.sql
} | docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow < db/004-account-management.sql
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow < db/005-visits.sql
if [[ ${MEDIFLOW_AI:-false} == true ]]; then
  docker compose --profile ai up --detach --wait ollama
  docker compose --profile ai exec -T ollama ollama pull qwen2.5:1.5b
fi
docker compose up --build --detach server
