#!/usr/bin/env bash
# Runs only against disposable demo accounts and fixtures in CI.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
expect_status() {
  local expected=$1
  shift
  local code
  code=$(session_request -sS --max-time 5 -o /dev/null -w '%{http_code}' "$@")
  if [[ "$code" != "$expected" ]]; then
    echo "Expected HTTP $expected, received $code" >&2
    exit 1
  fi
}
post_json() {
  expect_status "$1" -H 'Content-Type: application/json' --data "$3" "$service/$2"
}
# A client cannot supply its own role or sites on login.
login_status() {
  curl -sS --max-time 5 -o /dev/null -w '%{http_code}' \
    -H 'Content-Type: application/json' --data-binary @- "$service/login"
}
test "$(jq -nc '{username:"gast",password:"invalid"}' | login_status)" = 401
test "$(jq -nc '{username:"gast",password:"invalid",role:"manager"}' | login_status)" = 400
test "$(jq -nc '{username:"nord",password:"invalid",sites:["center"]}' | login_status)" = 400
for path in session summary 'queue?site=center' 'reservations?day=2098-04-04'; do
  test "$(curl -sS --max-time 5 -o /dev/null -w '%{http_code}' "$service/$path")" = 401
done
for path in queue reservations; do
  test "$(curl -sS -X POST --max-time 5 -o /dev/null -w '%{http_code}' "$service/$path")" = 401
done

ticket='{"site":"center","code":"A12","stage":"called","version":0}'
booking=$(jq -nc --arg id "$(openssl rand -hex 16)" \
  '{action:"reserve",id:$id,site:"center",slot:"2098-04-04T08:30"}')
start_session gast
session_request -fsS "$service/session" | jq -e '.role=="guest" and .sites==["center"] and (has("token")|not)'
session_request -fsS "$service/summary" | jq -e '[.sites[].site]==["center"]'
expect_status 403 "$service/queue?site=center"
expect_status 403 "$service/reservations?day=2098-04-04"
post_json 403 queue "$ticket"
post_json 403 reservations "$booking"
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U postgres -d mediflow \
  -c "UPDATE demo_sessions SET expires_at=now() WHERE username='gast'"
expect_status 401 "$service/session"
expect_status 401 "$service/summary"

start_session nord
session_request -fsS "$service/session" | jq -e '.role=="reception" and .sites==["north"]'
session_request -fsS "$service/summary" | jq -e '[.sites[].site]==["north"]'
expect_status 200 "$service/queue?site=north"
expect_status 403 "$service/queue?site=center"
post_json 403 queue "$ticket"
post_json 403 reservations "$booking"
post_json 403 reservations "$(jq -c '.action="cancel"' <<< "$booking")"
session_request -fsS "$service/reservations?day=2098-04-04" |
  jq -e '[.occupied[].site]==["north"]'
expect_status 200 -X POST "$service/logout"
expect_status 401 "$service/session"
expect_status 401 "$service/queue?site=north"

start_session mitte
expect_status 200 "$service/queue?site=center"
expect_status 403 "$service/queue?site=north"
session_request -fsS "$service/reservations?day=2098-04-04" |
  jq -e '[.occupied[].site]==["center"]'
end_session

start_session leitung
session_request -fsS "$service/session" | jq -e '.role=="manager" and .sites==["center","north"]'
expect_status 200 "$service/queue?site=center"
expect_status 200 "$service/queue?site=north"
end_session
echo "Session, role and site checks passed."
