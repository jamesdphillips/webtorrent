# One live OS socket, with a controllable stdin that stays open.
set -eu
directory=$1; port=$2; host=$3; role=$4
mkfifo "$directory/in"
exec 3<>"$directory/in"
child=
trap '[ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }' 0
trap 'exit 143' HUP INT TERM
if [ "$role" = listen ]; then
    nc -w 15 -l :: "$port" < "$directory/in" > "$directory/out" 3>&- & child=$!
else
    nc -w 15 "$host" "$port" < "$directory/in" > "$directory/out" 3>&- & child=$!
fi
printf '%s\n' "$child" > "$directory/pid"
wait "$child"
