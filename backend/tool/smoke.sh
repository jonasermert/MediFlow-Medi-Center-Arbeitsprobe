#!/usr/bin/env bash
set -euo pipefail
url=http://127.0.0.1:8082/api/summary
curl --fail --silent --show-error --retry 20 --retry-delay 2 --retry-all-errors --max-time 4 "$url" |
  jq -e '.source == "synthetic" and
    [.sites[].site] == ["center", "north"] and
    all(.sites[]; (.waiting + .called + .completed) == 3)'
status=$(curl --silent --show-error --max-time 4 --request POST -o /dev/null -w '%{http_code}' "$url")
test "$status" = 405
