set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-reorder.XXXXXXXX")
server=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
trap 'stop_children "$server";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
for family in 4 6;do
    root=$work/$family;mkdir "$root"
    if [ "$family" -eq 4 ];then host=127.0.0.1;else host=::1;fi
    dash test/utp-reorder-peer.sh "$root" server "$host" "$work/udp" > "$root/server.log" 2>&1 & server=$!
    if ! dash test/utp-reorder-peer.sh "$root" client "$host" "$work/udp" > "$root/client.log" 2>&1;then
        cat "$root/client.log" "$root/server.log" >&2;exit 1
    fi
    wait "$server";server=
    awk 'BEGIN{for(i=0;i<512;i++)printf "%c",i%256;for(i=0;i<512;i++)printf "%c",(127+i)%256;printf "%c%c%c",254,255,0}' > "$work/expected"
    cmp "$work/expected" "$root/server/received"
done
printf 'PASS: uTP IPv4/IPv6 reordered bytes, duplicate integrity, gap/FIN SACKs, EOF, window reopening\n'
