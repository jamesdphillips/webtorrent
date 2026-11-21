# A fixed HTTP body, served by the OS netcat for download tests.
set -eu
port=$1
body=$2
status=${3-200 OK}
mkfifo "$body.requests" "$body.replies"
{ printf 'HTTP/1.1 %s\r\nContent-Length: %s\r\nConnection: close\r\n\r\n' "$status" "$(wc -c < "$body")"
  cat "$body"
} > "$body.response"
child=
trap 'kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; exit' TERM INT HUP
exec 3<>"$body.replies"
nc -k -l 127.0.0.1 "$port" <"$body.replies" >"$body.requests" & child=$!
exec 4<"$body.requests"
if [ -n "${4-}" ];then . ./test/listen-port.sh;test_listen_port "$child" "$4";fi
cr=$(printf '\r')
while IFS= read -r line; do
    case $line in GET\ *) printf '%s\n' "$line" >> "$body.log" ;; esac
    case $line in "$cr") cat "$body.response" >&3 ;; esac
done <&4
