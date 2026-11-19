set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/peer/connect.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-close.XXXXXXXX")
trap 'rm -rf "$work"' 0
build_datagram "$work/clock"
(
    net=;read_child=
    trap 'stop_children "$read_child" "$net"' 0
    mkfifo "$work/input"
    exec 3<>"$work/input"
    (exec 3>&- 4<"$work/input";: > "$work/net-ready";cat <&4 > "$work/received";: > "$work/eof") & net=$!
    peer_dial=utp
    tries=0
    until [ -f "$work/net-ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
    printf hi >&3
    peer_disconnect
    [ -f "$work/eof" ]
    [ "$(cat "$work/received")" = hi ]
    [ -z "$net" ]
)
for peer_dial in tcp utp;do
    (
        read_child=;net=
        trap 'stop_children "$read_child" "$net"' 0
        sleep 60 & net=$!
        owned=$net
        started=$(transport_now "$work/clock")
        peer_disconnect
        finished=$(transport_now "$work/clock")
        if kill -0 "$owned" 2>/dev/null;then exit 1;fi
        elapsed=$((finished-started))
        if [ "$peer_dial" = utp ];then [ "$elapsed" -ge 2900 ];fi
        [ "$elapsed" -lt 7000 ]
    )
done
printf 'PASS: peer closure sends EOF, bounds an unresponsive uTP driver, and stops TCP promptly\n'
