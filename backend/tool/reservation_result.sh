# Compare the entire response, including the requested site and wall time.
reservation_result() {
  local prefix=$1 code=$2 state=$3 site=$4 slot=$5
  [[ $(cat "$prefix.status") == "$code" ]] || return 1
  jq -se --arg id "$(cat "$prefix.id")" --arg state "$state" --arg site "$site" --arg slot "$slot" \
    '. == [{id:$id,state:$state,site:$site,slot:$slot}]' "$prefix.json" >/dev/null
}
