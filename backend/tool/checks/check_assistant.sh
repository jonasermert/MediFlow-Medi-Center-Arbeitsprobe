#!/usr/bin/env bash
# Run on the disposable local stack. Only synthetic questions are sent.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
url="$service/assistant"
question='{"site":"center","question":"Wann wird die Post abgeholt?"}'
ask() {
  session_request -fsS --max-time 45 -H 'Content-Type: application/json' --data "$1" "$url"
}
status() {
  local actual
  actual=$(session_request -sS --max-time 5 -H 'Content-Type: application/json' \
    --data "$2" "$url" -o /dev/null -w '%{http_code}')
  test "$actual" = "$1"
}

if [[ ${1:-} == fallback ]]; then
  start_session mitte
  ask "$question" | jq -e '.mode=="unavailable" and .sources[0].id=="M-02" and
    .sources[0].quotes==.sources[0].sentences'
  end_session
  echo 'Unavailable model returned labeled original evidence.'
  exit 0
fi

if [[ ${MEDIFLOW_AI:-false} == true ]]; then
  start_session mitte
  ask "$question" | jq -e '.mode=="model" and .sources[0].id=="M-02" and
    (.sources[0].quotes | join(" ") | contains("13:30"))'
  end_session
  start_session nord
  ask "$(jq -c '.site="north"' <<< "$question")" |
    jq -e '.mode=="model" and [.sources[].id]==["N-02"] and
      (.sources[0].quotes | join(" ") | contains("14:30"))'
  end_session
  echo 'Ollama returned grounded answers for both sites.'
  exit 0
fi

test "$(curl -sS --max-time 5 -H 'Content-Type: application/json' \
  --data "$question" "$url" -o /dev/null -w '%{http_code}')" = 401
start_session gast
status 403 "$question"
end_session
start_session nord
status 403 "$question"
status 400 '{"site":"north","question":" "}'
status 400 '{"site":"north","question":"Monatsbericht","role":"manager"}'
status 400 '{"site":"north","question":"Post","history":[]}'
status 400 "$(jq -nc '{site:"north",question:("x"*241)}')"
status 413 "$(jq -nc '{site:"north",question:("x"*1200)}')"
ask '{"site":"north","question":"Monatsbericht"}' | jq -e '.mode=="none" and .sources==[]'
ask '{"site":"north","question":"Postabholung in Mitte"}' | jq -e '.mode=="none" and .sources==[]'
ask '{"site":"north","question":"Wann kommt die Post?"}' |
  jq -e '.mode=="search" and .site=="north" and [.sources[].id]==["N-02"] and
      (.sources[0].quotes | join(" ") | contains("14:30"))'
end_session
start_session leitung
ask "$question" | jq -e '[.sources[].id]==["M-02"] and .sources[0].site=="center"'
ask '{"site":"north","question":"Monatsbericht"}' | jq -e '[.sources[].id]==["L-01"]'
ask '{"site":"north","question":"Wo ist die Bushaltestelle?"}' | jq -e '.mode=="none" and .sources==[]'
end_session
echo 'Assistant HTTP, role, site and evidence checks passed.'
