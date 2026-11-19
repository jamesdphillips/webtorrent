set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-loss.XXXXXXXX")
server=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
trap 'stop_children "$server";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
for family in 4 6;do
    root=$work/$family;mkdir "$root"
    if [ "$family" -eq 4 ];then host=127.0.0.1;else host=::1;fi
    dash test/utp-loss-peer.sh "$root" server "$host" "$work/udp" > "$root/server.log" 2>&1 & server=$!
    if ! dash test/utp-loss-peer.sh "$root" client "$host" "$work/udp" > "$root/client.log" 2>&1;then
        cat "$root/client.log" "$root/server.log" >&2;exit 1
    fi
    wait "$server";server=
    awk 'BEGIN{for(s=0;s<5;s++)for(i=0;i<64;i++)printf "%c",(s*37+i)%256}' > "$work/expected"
    cmp "$work/expected" "$root/server/received"
    [ -s "$root/client/fast" ] && [ -s "$root/client/timeout" ]
    if [ "${UTP_CONGESTION-no}" = yes ];then
        [ -s "$root/client/cc-fast" ] && [ -s "$root/client/cc-timeout" ]
    fi
    awk '{if($1!=4 || $3<$2+500 || $4<$3)exit 1}' "$root/client/timeout"
    for seq in 0 4;do
        dd if="$root/client/drop-$seq" bs=1 skip=20 2>/dev/null > "$work/before"
        dd if="$root/client/retry-$seq" bs=1 skip=20 2>/dev/null > "$work/after"
        cmp "$work/before" "$work/after"
    done
done
printf 'PASS: uTP IPv4/IPv6 fast and timed loss recovery, retained payloads, ordered bytes, FIN acknowledgment\n'
