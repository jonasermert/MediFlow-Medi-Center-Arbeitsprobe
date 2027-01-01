#!/usr/bin/env bash
# Synthetic dates and request IDs for the disposable CI database.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
source tool/support/reservation_result.sh
start_session leitung
url=http://127.0.0.1:8082/api/reservations
work=$(mktemp -d)
trap 'rm -rf "$work"; end_session' EXIT
day=2098-04-04
time=${day}T08:30
availability() {
  local requested_day=${1:-$day}
  session_request -fsS --max-time 5 "$url?day=$requested_day"
}
send_request() {
  local key=$1 verb=$2 site=$3 slot=$4 name=$5
  local body
  printf "%s" "$key" > "$work/$name.id"
  body=$(jq -nc --arg id "$key" --arg verb "$verb" --arg site "$site" --arg slot "$slot" \
    '{id:$id,action:$verb,site:$site,slot:$slot}')
  session_request -sS --max-time 5 -H 'Content-Type: application/json' --data "$body" \
    -o "$work/$name.json" -w '%{http_code}\n' "$url" > "$work/$name.status"
}
expect_result() {
  reservation_result "$work/$1" "$2" "$3" "${4:-center}" "${5:-$time}" || {
    echo "Unexpected reservation response for $1" >&2
    return 1
  }
}
last_sunday_of_month() {
  local year=$1 month=$2 day=31 adjusted_year=$1
  local -a offsets=(0 0 3 2 5 0 3 5 1 4 6 2 4)
  if (( month < 3 )); then
    ((adjusted_year -= 1))
  fi
  while :; do
    local weekday=$(((adjusted_year + adjusted_year / 4 - adjusted_year / 100 + \
      adjusted_year / 400 + offsets[month] + day) % 7))
    (( weekday == 0 )) && break
    ((day -= 1))
  done
  printf '%04d-%02d-%02d' "$year" "$month" "$day"
}

one=$(printf '%032x' 1)
two=$(printf '%032x' 2)
third=$(printf '%032x' 3)
fourth=$(printf '%032x' 4)
availability | jq -e '.occupied == []'
send_request "$one" reserve center "$time" one &
first=$!
send_request "$two" reserve center "$time" two &
second=$!
wait "$first"
wait "$second"
winner=$one
loser=$two
if [[ $(cat "$work/one.status") == 409 ]]; then
  winner=$two
  loser=$one
  expect_result one 409 conflict
  expect_result two 200 confirmed
else
  expect_result one 200 confirmed
  expect_result two 409 conflict
fi
availability | jq -e --arg slot "$time" '.occupied == [{site:"center",slot:$slot}]'
send_request "$winner" reserve center "$time" replay
expect_result replay 200 confirmed
availability | jq -e --arg slot "$time" '.occupied == [{site:"center",slot:$slot}]'
send_request "$winner" cancel north "$time" wrong
test "$(cat "$work/wrong.status")" = 422
send_request "$third" cancel center "$time" missing
expect_result missing 200 cancelled
send_request "$third" reserve center "$time" delayed
expect_result delayed 200 cancelled
availability | jq -e --arg slot "$time" '.occupied == [{site:"center",slot:$slot}]'
send_request "$fourth" reserve north "$time" north
expect_result north 200 confirmed north
availability | jq -e '.occupied | length == 2'
send_request "$winner" cancel center "$time" cancel
expect_result cancel 200 cancelled
send_request "$winner" reserve center "$time" late
expect_result late 200 cancelled
send_request "$loser" reserve center "$time" retry
expect_result retry 409 conflict
send_request "$(printf '%032x' 5)" reserve center "$time" freed
expect_result freed 200 confirmed
send_request "$winner" cancel center "$time" replaycancel
expect_result replaycancel 200 cancelled
availability | jq -e '.occupied | length == 2'
send_request "$(printf '%032x' 6)" reserve center 2001-02-01T10:00 past
expect_result past 409 expired center 2001-02-01T10:00
# Both historical clock changes are valid dates. A stale claim must expire.
send_request "$(printf '%032x' 7)" reserve center 2001-03-25T08:00 spring
expect_result spring 409 expired center 2001-03-25T08:00
send_request "$(printf '%032x' 8)" reserve center 2001-10-28T17:30 autumn
expect_result autumn 409 expired center 2001-10-28T17:30
send_request "$(printf '%032x' 9)" reserve center 2098-04-04T17:30 finalslot
expect_result finalslot 200 confirmed center 2098-04-04T17:30
send_request "$(printf '%032x' 9)" cancel center 2098-04-04T17:30 release
expect_result release 200 cancelled center 2098-04-04T17:30
for invalid in 2098-02-30T09:00 2098-04-04T07:30 2098-04-04T08:15 \
  2098-04-04T18:00 2098-04-04T08:00Z 2098-04-04T08:00+02:00 \
  2001-03-25T02:30 2001-10-28T02:30; do
  send_request "$one" reserve center "$invalid" invalid
  test "$(cat "$work/invalid.status")" = 400
done
current_year=$(date +%Y)
test_year=$((current_year + 100))
spring_day=$(last_sunday_of_month "$test_year" 3)
autumn_day=$(last_sunday_of_month "$test_year" 10)
spring_slot=${spring_day}T08:30
autumn_slot=${autumn_day}T09:00
# Berliner Wandzeiten außerhalb der doppeldeutigen und nicht existierenden 02-Uhr-Stunde.
availability "$spring_day" | jq -e --arg slot "$spring_slot" \
  '[.occupied[] | select(.site=="center" and .slot==$slot)] | length == 0'
send_request "$(printf '%032x' 10)" reserve center "$spring_slot" spring
expect_result spring 200 confirmed center "$spring_slot"
availability "$spring_day" | jq -e --arg slot "$spring_slot" \
  '.occupied | any(.site=="center" and .slot==$slot)'
availability "$autumn_day" | jq -e --arg slot "$autumn_slot" \
  '[.occupied[] | select(.site=="north" and .slot==$slot)] | length == 0'
send_request "$(printf '%032x' 11)" reserve north "$autumn_slot" autumn
expect_result autumn 200 confirmed north "$autumn_slot"
availability "$autumn_day" | jq -e --arg slot "$autumn_slot" \
  '.occupied | any(.site=="north" and .slot==$slot)'
test "$(session_request -sS --max-time 5 -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' \
  --data "{\"site\":\"center\",\"slot\":\"$time\",\"action\":\"reserve\",\"id\":\"$one\",\"title\":\"demo\"}" "$url")" = 400
echo 'Reservierungsrennen, Absage, Wiederholung und Sommerzeit-Randfälle bestanden.'
