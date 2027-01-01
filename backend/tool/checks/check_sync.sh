#!/usr/bin/env bash
# This contract check mutates synthetic fixtures in the disposable CI database.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
start_session leitung
base=http://127.0.0.1:8082/api
work=$(mktemp -d)
trap 'rm -rf "$work"; end_session' EXIT
get_json() {
  session_request -fsS --max-time 5 "$base/$1"
}
post_ticket() {
  session_request -sS --max-time 5 -H 'Content-Type: application/json' --data "$1" \
    -o "$work/$2.json" -w '%{http_code}\n' "$base/queue" > "$work/$2.status"
}

get_json summary | jq -e '.sites == [
  {site:"center", waiting:2, called:1, completed:0},
  {site:"north", waiting:1, called:1, completed:1}
]'
get_json 'queue?site=north' > "$work/north"
jq -e '.tickets[1] == {code:"A13",stage:"done",version:1}' "$work/north"
get_json 'queue?site=center' | jq -e '.site == "center" and
  .tickets[0] == {code:"A12", stage:"waiting", version:0}'
test "$(session_request -sS --max-time 5 -o /dev/null -w '%{http_code}' "$base/queue?site=other")" = 400
post_ticket '{"site":"center","code":"A12","stage":"unknown","version":0}' bad
test "$(cat "$work/bad.status")" = 400
post_ticket '{"site":"center","code":"A12","stage":"done","version":0,"title":"demo"}' extra
test "$(cat "$work/extra.status")" = 400
post_ticket '{' invalid
test "$(cat "$work/invalid.status")" = 400

call='{"site":"center","code":"A12","stage":"called","version":0}'
done_ticket='{"site":"center","code":"A12","stage":"done","version":0}'
post_ticket "$call" first
test "$(cat "$work/first.status")" = 200
jq -e '. == {site:"center",code:"A12",stage:"called",version:1}' "$work/first.json"
post_ticket "$call" replay
test "$(cat "$work/replay.status")" = 200
cmp "$work/first.json" "$work/replay.json"
post_ticket "$done_ticket" stale
test "$(cat "$work/stale.status")" = 409
cmp "$work/first.json" "$work/stale.json"
get_json summary | jq -e '.sites[0] == {site:"center",waiting:1,called:2,completed:0}'

# Two writers racing for the same version must see a single winner.
post_ticket '{"site":"center","code":"A12","stage":"done","version":1}' one &
first=$!
post_ticket '{"site":"center","code":"A12","stage":"waiting","version":1}' two &
second=$!
wait "$first" "$second"
test "$(sort "$work/one.status" "$work/two.status" | paste -sd,)" = 200,409
cmp "$work/one.json" "$work/two.json"
jq -e '.version == 2' "$work/one.json"
get_json 'queue?site=north' | cmp "$work/north" -
echo "Queue sync contract passed."
