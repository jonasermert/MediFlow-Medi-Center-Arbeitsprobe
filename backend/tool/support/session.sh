# Shared by the loopback smoke test and disposable CI fixtures.
# Avoid printing credentials or passing them as command-line arguments.
set +x
service=http://127.0.0.1:8082/api

start_session() {
  local user=$1
  session_token=$(
    awk -F= -v name="$user" '$1==name {print $2}' .env.accounts |
      jq -cR --arg user "$user" '{username:$user,password:.}' |
      curl -fsS --max-time 8 -H 'Content-Type: application/json' \
        --data-binary @- "$service/login" | jq -er '.token'
  )
  test -n "$session_token"
}

session_request() {
  curl -H @- "$@" <<< "Authorization: Bearer $session_token"
}

end_session() {
  session_request -fsS --max-time 5 -X POST "$service/logout" -o /dev/null
  unset session_token
}
