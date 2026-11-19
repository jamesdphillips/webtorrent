set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-tcp-accept.XXXXXXXX")
listener= clients=
cleanup() {
    for pid in $clients "$listener"; do [ -z "$pid" ] || { kill "$pid" 2>/dev/null || :;wait "$pid" 2>/dev/null || :; };done
    if [ "${KEEP_WORK-no}" = yes ]; then printf 'Kept: %s\n' "$work" >&2;else rm -rf "$work";fi
}
trap cleanup 0
trap 'exit 143' INT TERM HUP
dash bin/webtorrent-build-datagram "$work/pipe"
printf '%s\n' "$work/pipe" > "$work/binary"
awk 'BEGIN{for(i=0;i<256;i++)printf "%c",i}' > "$work/payload"
port=$((42000+$$%10000))
"$work/pipe" listen "$port" /bin/sh "$PWD/test/tcp-listener-proof.sh" "$work" > "$work/listener.out" 2> "$work/error" & listener=$!
tries=0
until [ -f "$work/listening" ]; do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
if "$work/pipe" listen "$port" /bin/sh -c :;then exit 1;fi
if "$work/pipe" accept /bin/sh -c : 3<&-;then exit 1;fi
for slot in 1 2 3 4; do
    host=127.0.0.1;[ "$slot" -le 2 ] || host=::1
    nc -w 10 "$host" "$port" < "$work/payload" > "$work/client.$slot" & clients="$clients $!"
done
tries=0
while [ "$(find "$work" -name 'ready.*' | wc -l)" -ne 4 ]; do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
for file in "$work"/received.*; do cmp "$work/payload" "$file";done
for pid in $(cat "$work/children"); do
    kill -0 "$pid"
    [ "$(ps -o pgid= -p "$pid" | tr -d ' ')" = "$pid" ]
done
: > "$work/release"
for pid in $clients; do wait "$pid";done
clients=
wait "$listener";listener=
"$work/pipe" listen "$port" /bin/sh -c :
for slot in 1 2 3 4;do cmp "$work/payload" "$work/client.$slot";done
[ ! -s "$work/listener.out" ]
printf 'PASS: one shared TCP listener, four held IPv4/IPv6 peers, all binary bytes, clean exit\n'
