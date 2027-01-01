#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source ../tool/support/reservation_result.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
p=$work/sample
slot=2098-04-04T08:30
printf "%032x" 1 > "$p.id"
printf '200\n' > "$p.status"
echo '{"id":"00000000000000000000000000000001","site":"center","slot":"2098-04-04T08:30","state":"confirmed"}' > "$p.json"
reservation_result "$p" 200 confirmed center "$slot"
reject() {
  if reservation_result "$p" "$@"; then
    echo "Unexpected acceptance: $*" >&2
    exit 1
  fi
}
reject 409 confirmed center "$slot"
reject 200 conflict center "$slot"
reject 200 confirmed north "$slot"
reject 200 confirmed center 2098-04-04T09:00
echo '{"id":"00000000000000000000000000000001","site":"center","slot":"2098-04-04T08:30","state":"confirmed","extra":1}' > "$p.json"
reject 200 confirmed center "$slot"
echo '{"site":"center","slot":"2098-04-04T08:30","state":"confirmed"}' > "$p.json"
reject 200 confirmed center "$slot"
echo '{"id":"00000000000000000000000000000002","site":"center","slot":"2098-04-04T08:30","state":"confirmed"}' > "$p.json"
reject 200 confirmed center "$slot"
echo 'Reservation response contract passed with seven negative controls.'
