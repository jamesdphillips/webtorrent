set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-pool.XXXXXXXX")
server=;first=;last=;guard=
cleanup() {
    status=$?
    stop_children "$guard" "$first" "$last" "$server"
    if [ "$status" -eq 0 ];then rm -rf "$work";else printf 'Kept %s\n' "$work" >&2;fi
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
awk 'BEGIN{for(i=0;i<16385;i++)printf "%c",(i*37)%256}' > "$work/first-in"
awk 'BEGIN{for(i=0;i<21001;i++)printf "%c",(i*11+7)%256}' > "$work/last-in"
dash test/utp-pool-server.sh "$work/server" "$work/udp" > "$work/server.out" 2> "$work/server.error" & server=$!
tries=0
until [ -f "$work/server/ready" ];do
    tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .1
done
port=$(od -An -j2 -N2 -tu1 "$work/server/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
dash test/utp-stream-peer.sh "$work/first" connect 127.0.0.1 "$port" "$work/udp" < "$work/first-in" > "$work/first-out" 2> "$work/first.error" & first=$!
dash test/utp-stream-peer.sh "$work/last" connect ::1 "$port" "$work/udp" < "$work/last-in" > "$work/last-out" 2> "$work/last.error" & last=$!
( trap - 0; sleeper=;trap 'stop_children "$sleeper"' 0;trap 'exit 143' INT HUP TERM;sleep 240 & sleeper=$!;wait "$sleeper";kill -TERM "$$" 2>/dev/null || : ) & guard=$!
status=0;wait "$first" || status=$?
[ "$status" -eq 0 ] || { cat "$work/first.error" "$work/server.error";exit 1; }
first=
wait "$last" || { cat "$work/last.error" "$work/server.error";exit 1; }
last=
cmp "$work/first-in" "$work/first-out"
cmp "$work/last-in" "$work/last-out"
[ -f "$work/server/simultaneous" ]
[ -f "$work/server/fd3-preserved" ]
until [ -f "$work/server/drained" ];do kill -0 "$server";sleep .1;done
printf 'PASS: simultaneous IPv4/IPv6 uTP streams on one UDP port, isolated binary bytes and EOF\n'
