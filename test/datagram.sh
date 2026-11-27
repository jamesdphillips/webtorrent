set -eu
cd "$(dirname "$0")/.."
for runner in dash /bin/sh;do UDP_CLOSE_SHELL=$runner "$runner" test/udp-close.sh;done
LIB_DIR=$PWD/lib
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-datagram-test.XXXXXXXX")
udp_pid= udp_reader= server=
cleanup() {
    udp_close
    [ -z "$server" ] || { kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; }
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
. lib/native/datagram.sh
. lib/core/clock.sh
udp_binary=$work/datagram
script/build-datagram "$udp_binary"
(
    trap udp_close 0
    udp_open "$work/echo" 0
    cp "$udp_dir/local" "$work/server-address"
    for message in 1 2 3 4; do
        udp_timeout 5000
        udp_receive
        udp_send "$udp_dir/from" "$udp_dir/body"
    done
) & server=$!
udp_open "$work/socket" 0
tries=0
until [ -s "$work/server-address" ]; do
    tries=$((tries+1)); [ "$tries" -lt 5 ] || exit 1; sleep 1
done
port=$(od -An -v -tu1 "$work/server-address" | awk '{for(i=1;i<=NF;i++)b[++n]=$i} END{print b[3]*256+b[4]}')
for host in 127.0.0.1 ::1; do
    "$udp_binary" resolve "$host" "$port" > "$work/destination"
    awk 'BEGIN{for(i=0;i<50000;i++) printf "%c",i%256}' > "$work/want"
    udp_timeout 5000
    udp_send "$work/destination" "$work/want"
    udp_receive
    cmp "$udp_dir/body" "$work/want"
    cmp "$udp_dir/from" "$work/destination"
    : > "$work/want"
    udp_send "$work/destination" "$work/want"
    udp_receive
    [ ! -s "$udp_dir/body" ]
done
wait "$server"; server=
# An invalid IPv6 scope must not destroy a shared socket used for other peers.
od -An -v -tu1 "$work/destination" | awk '
{for(i=1;i<=NF;i++)b[++n]=$i}
END{b[9]=254;b[10]=128;for(i=25;i<=28;i++)b[i]=255;for(i=1;i<=28;i++)printf "%c",b[i]}' > "$work/unreachable"
printf probe > "$work/want"
udp_timeout 100
udp_send "$work/unreachable" "$work/want"
if udp_receive; then exit 1; else [ "$?" -eq 2 ]; fi
first=$(transport_now "$udp_binary")
udp_timeout 100
if udp_receive; then exit 1; else [ "$?" -eq 2 ]; fi
second=$(transport_now "$udp_binary")
[ "$((second-first))" -ge 80 ]
udp_timeout 1000
udp_timeout -1
sleep 2
port=$(od -An -v -tu1 "$udp_dir/local" | awk '{for(i=1;i<=NF;i++)b[++n]=$i} END{print b[3]*256+b[4]}')
"$udp_binary" resolve ::1 "$port" > "$work/destination"
udp_timeout 2000
printf done > "$work/want"
udp_send "$work/destination" "$work/want"
udp_receive
cmp "$udp_dir/body" "$work/want"
otool -L "$udp_binary" > "$work/libraries"
awk 'NR>1 {if($1!="/usr/lib/libSystem.B.dylib") exit 1;n++} END{if(n!=1)exit 1}' "$work/libraries"
printf 'PASS: IPv4/IPv6 UDP, 50 KiB binary datagrams, endpoints, empty messages, clock, deadlines\n'
