# Invoked through a connected socket on stdin/stdout.
set -eu
root=$1
exec 4<&0
reader= sleeper=
trap 'for pid in "$reader" "$sleeper";do [ -z "$pid" ] || { kill "$pid" 2>/dev/null || :;wait "$pid" 2>/dev/null || :; };done' 0
trap 'exit 143' INT TERM HUP
dd bs=1 count=256 <&4 > "$root/received.$$" 2>/dev/null & reader=$!
wait "$reader";reader=
[ "$(wc -c < "$root/received.$$")" -eq 256 ]
: > "$root/ready.$$"
while [ ! -f "$root/release" ]; do sleep .1 & sleeper=$!;wait "$sleeper";sleeper=;done
cat "$root/received.$$"
