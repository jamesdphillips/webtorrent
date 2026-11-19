# One inherited listening fd, four simultaneously accepted streams.
set -eu
root=$1
binary=$(cat "$root/binary")
children=
trap 'for pid in $children;do kill -TERM -- "-$pid" 2>/dev/null || kill "$pid" 2>/dev/null || :;wait "$pid" 2>/dev/null || :;done' 0
trap 'exit 143' INT TERM HUP
for slot in 1 2 3 4; do
    "$binary" accept /bin/sh "$PWD/test/tcp-echo-worker.sh" "$root" & children="$children $!"
done
printf '%s\n' "$children" > "$root/children"
: > "$root/listening"
for pid in $children; do wait "$pid";done
