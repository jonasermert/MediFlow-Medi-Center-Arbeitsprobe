#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
start_session mitte
trap 'end_session' EXIT
url="$service/visits"
id=$(openssl rand -hex 16)
send() {
  local data
  data=$(jq -nc --arg id "$id" --arg stage "$1" --argjson rev "$2" \
    '{site:"center",id:$id,stage:$stage,revision:$rev,arrived:1800000000000,area:"main",priority:false,calls:1}')
  session_request -sS -H 'Content-Type: application/json' --data "$data" \
    -o /dev/null -w '%{http_code}' "$url"
}
test "$(send waiting 0)" = 200
test "$(send waiting 0)" = 200
test "$(send called 1)" = 200
test "$(send voided 1)" = 409
test "$(session_request -sS -o /dev/null -w '%{http_code}' "$url?site=north")" = 403
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow <db/005-visits.sql
session_request -fsS "$url?site=center" | jq -e --arg id "$id" \
 '.visits | any(.id==$id and .revision==2 and .stage=="called" and (has("patient_id")|not))'
test "$(send done 2)" = 200
test "$(send waiting 3)" = 409
end_session
start_session gast
test "$(session_request -sS -o /dev/null -w '%{http_code}' "$url?site=center")" = 403
echo 'Besuchsabgleich, Wiederholung, Konflikte, Migration und Rechte bestanden.'
