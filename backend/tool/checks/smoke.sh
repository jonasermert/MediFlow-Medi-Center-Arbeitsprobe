#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source tool/support/session.sh
status=$(curl -sS --retry 20 --retry-delay 2 --retry-all-errors --max-time 4 \
  -o /dev/null -w '%{http_code}' "$service/session")
test "$status" = 401
start_session leitung
trap 'end_session' EXIT
session_request -fsS --max-time 5 "$service/summary" |
  jq -e '.source == "synthetic" and
    [.sites[].site] == ["center", "north"] and
    all(.sites[]; (.waiting + .called + .completed) == 3)'
status=$(session_request -sS --max-time 5 --request POST -o /dev/null -w '%{http_code}' "$service/summary")
test "$status" = 405
