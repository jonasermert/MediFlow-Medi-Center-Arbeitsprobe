#!/usr/bin/env bash
# Run only on a disposable demo stack, after setup.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
sql() {
  docker compose exec -T db psql -X -qAt -v ON_ERROR_STOP=1 -U postgres -d mediflow "$@"
}
# Install the previous schema with synthetic seed data, close the connection,
# upgrade in a second connection and reopen twice. Isolate from the live tables.
fixture="account_upgrade_$(openssl rand -hex 6)"
name="test_$(openssl rand -hex 6)"
cleanup() {
  sql -c "DROP SCHEMA IF EXISTS $fixture CASCADE; DELETE FROM demo_accounts WHERE username='$name';" >/dev/null
}
trap cleanup EXIT
sql -c "CREATE SCHEMA $fixture"
in_fixture() {
  { echo "SET search_path TO $fixture, public;"; cat; } | sql
}
seed_previous() {
  {
    echo 'BEGIN; CREATE TEMP TABLE seed_passwords ON COMMIT DROP AS
      SELECT username, encode(gen_random_bytes(16), $$hex$$) AS secret
      FROM unnest(ARRAY[$$leitung$$,$$mitte$$,$$nord$$,$$gast$$]) AS accounts(username);'
    cat db/003-accounts.sql
  } | in_fixture
}
seed_previous
test "$(sql -c "SELECT count(*) FROM $fixture.demo_accounts")" = 4
in_fixture < db/004-account-management.sql
test "$(sql -c "SELECT count(*) FROM $fixture.demo_accounts WHERE active AND revision=1")" = 4
sql -c "UPDATE $fixture.demo_accounts SET active=false, site='north', revision=2 WHERE username='mitte'"
seed_previous
in_fixture < db/004-account-management.sql
test "$(sql -c "SELECT count(*) FROM $fixture.demo_accounts WHERE NOT active AND revision=2 AND site='north' AND username='mitte'")" = 1

url="$service/accounts"
status() {
  local expected=$1
  shift
  test "$(session_request -sS --max-time 8 -o /dev/null -w '%{http_code}' "$@")" = "$expected"
}
# Keep passwords and session headers off the command line.
save() {
  local expected=$1
  local code
  code=$(curl -sS --max-time 8 -H @<(printf 'Authorization: Bearer %s\n' "$session_token") \
    -H 'Content-Type: application/json' --data-binary @- "$url" -o /dev/null -w '%{http_code}')
  test "$code" = "$expected"
}
secret=$(openssl rand -hex 12)
credentials() {
  printf '%s\n' "$secret" | jq -Rc --arg name "$name" '{username:$name,password:.}'
}
create() {
  credentials | jq -c '. + {role:"reception",scope:"north"}' | save "$1"
}
login() {
  credentials | curl -fsS --max-time 8 -H 'Content-Type: application/json' --data-binary @- "$service/login" | jq -er '.token'
}
for user in gast mitte; do
  start_session "$user"
  status 403 "$url"
  create 403
  end_session
done
start_session leitung
admin=$session_token
session_request -fsS "$url" | jq -e 'all(.accounts[]; keys == ["active","revision","role","scope","username"])'
echo '{"username":"leitung","role":"guest","scope":"north","active":false,"revision":1}' | save 409
credentials | jq -c '. + {role:"reception",scope:"both"}' | save 400
create 200
create 409
first=$(login)
session_token=$first
status 200 "$service/queue?site=north"
status 403 "$service/queue?site=center"
session_token=$admin
edit() {
  jq -nc --arg user "$name" --argjson version "$1" --argjson active "$2" \
    '{username:$user,role:"guest",scope:"center",active:$active,revision:$version}' | save "$3"
}
edit 1 true 200
edit 1 false 409
session_token=$first
status 401 "$service/session"
second=$(login)
session_token=$second
status 403 "$service/queue?site=center"
session_request -fsS "$service/session" | jq -e '.role=="guest" and .sites==["center"]'
session_token=$admin
edit 2 false 200
session_token=$second
status 401 "$service/session"
test "$(credentials | curl -sS -H 'Content-Type: application/json' --data-binary @- \
  "$service/login" -o /dev/null -w '%{http_code}')" = 401
session_token=$admin
edit 3 true 200
end_session
session_token=$(login)
status 200 "$service/session"
end_session
echo 'Account migration, reopen, authorization, conflicts and session revocation passed.'
