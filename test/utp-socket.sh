set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-socket.XXXXXXXX")
server= stranger=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
trap 'stop_children "$server" "$stranger";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
for family in 4 6;do
    root=$work/$family;mkdir "$root"
    if [ "$family" -eq 4 ];then host=127.0.0.1;else host=::1;fi
    dash test/utp-socket-peer.sh "$root" server "$host" "$work/udp" > "$root/server.log" 2>&1 & server=$!
    dash test/utp-socket-peer.sh "$root" stranger "$host" "$work/udp" > "$root/stranger.log" 2>&1 & stranger=$!
    if ! dash test/utp-socket-peer.sh "$root" client "$host" "$work/udp" > "$root/client.log" 2>&1;then
        cat "$root/client.log" "$root/server.log" "$root/stranger.log" >&2;exit 1
    fi
    wait "$server";server=;wait "$stranger";stranger=
    awk 'BEGIN{for(i=0;i<1024;i++)printf "%c",i%256}' > "$work/forward"
    awk 'BEGIN{for(i=0;i<1024;i++)printf "%c",255-i%256}' > "$work/reverse"
    cmp "$work/forward" "$root/server/received"
    cmp "$work/reverse" "$root/client/received"
    grep '^phase connected$' "$root/server/state" >/dev/null
    grep '^phase connected$' "$root/client/state" >/dev/null
done
printf 'PASS: uTP IPv4/IPv6 connection proof, binary duplex, dropped first STATE, SYN replay, source binding\n'
