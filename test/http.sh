# Serve one fixed body with the system's BSD netcat.
set -eu
port=$1
body=$2
response=$body.http
requests=$body.requests
replies=$body.replies
mkfifo "$requests" "$replies"
{ printf 'HTTP/1.1 200 OK\r\nContent-Length: %s\r\nConnection: close\r\n\r\n' "$(wc -c < "$body" | tr -d ' ')"
  cat "$body"
} >"$response"
child=
trap 'kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; exit' TERM INT HUP
# Keep the reply pipe open between requests; nc keeps its listening socket.
exec 3<>"$replies"
nc -k -l 127.0.0.1 "$port" <"$replies" >"$requests" & child=$!
cr=$(printf '\r')
while IFS= read -r line; do
    case $line in "$cr") cat "$response" >&3 ;; esac
done <"$requests"
