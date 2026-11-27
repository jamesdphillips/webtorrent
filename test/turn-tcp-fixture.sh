set -eu
cd "$(dirname "$0")/.."
project=$PWD;LIB_DIR=$project/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LIB_DIR ICE_ROOT LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/../test/listen-port.sh"
. "$ICE_ROOT/turn-session.sh"
. "$ICE_ROOT/turn-socket.sh"
work=$(mktemp -d /tmp/webtorrent-turn-tcp.XXXXXXXX)
. "$project/test/ice-tcp-runtime.sh"
ice_tcp_runtime "$project/test/turn-fixture-"*.sh "$project/test/turn-base-transfer.sh"
listener= server= peer= udp_pid= udp_reader= turn_stream_reader=
clean(){
    result=$?;trap '' HUP INT TERM
    if command -v turn_tcp_extra_clean >/dev/null 2>&1;then turn_tcp_extra_clean;fi
    turn_socket_close||:;stop_children "$peer" "$server" "$listener";exec 9>&- 6>&-
    if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'TURN TCP files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
relay_server=$work/server
mkdir "$work/server" "$work/peer" "$work/config" "$work/client"
udp_binary=$work/udp;build_datagram "$udp_binary"
ln -s "$udp_binary" "$work/server/udp";ln -s "$udp_binary" "$work/peer/udp"
mkfifo "$work/in" "$work/out";exec 9<>"$work/out" 6<>"$work/in"
control_host=${TURN_FIXTURE_CONTROL_HOST-127.0.0.1}
case $control_host in 127.0.0.1|::1) ;;*) exit 1;;esac
set -- nc -l "$control_host" 0
[ "$control_host" != ::1 ]||set -- nc -6 -l "$control_host" 0
"$@" <"$work/out" >"$work/in" 9>&- 6>&- &listener=$!
test_listen_port "$listener" "$work/port";read -r tcp_port <"$work/port"
"$udp_binary" resolve "$control_host" "$tcp_port" >"$work/server/tcp-server-address"
od -An -v -tu1 "$work/server/tcp-server-address" | awk -f "$ICE_ROOT/endpoint.awk" >"$work/config/server"
printf tcp >"$work/config/transport"
printf user >"$work/config/username";printf pass >"$work/config/password"
[ -z "${TURN_RELAY_FAMILY-}" ] || printf %s "$TURN_RELAY_FAMILY" >"$work/config/relay-family"
peer_shell=${ICE_PEER_SHELL-dash}
TURN_FIXTURE_RELIABLE=yes TURN_FIXTURE_MODE=transport "$peer_shell" "$ICE_ROOT/turn-fixture-server.sh" "$work/server" \
    <"$work/in" >"$work/out" 9>&- 6>&- 2>"$work/server.log" &server=$!
exec 6>&-
if [ "${TURN_TCP_PEER-yes}" = yes ];then
    "$peer_shell" "$ICE_ROOT/turn-fixture-peer.sh" "$work/peer" >"$work/peer.log" 2>&1 9>&- &peer=$!
fi
tcp_client_address(){ tcp_peer_record "$listener" "$work/server" "$server"; }
tcp_peer_record(){
    tcp_listener=$1;tcp_destination=$2;tcp_server=$3
    limit=$(($(transport_now "$udp_binary")+15000))
    while :;do
        client_port=$(/usr/sbin/lsof -nP -a -p "$tcp_listener" -iTCP -sTCP:ESTABLISHED -Fn 2>/dev/null | awk '/^n.*->/{sub(/^.*:/,"");if($0~/^[0-9]+$/){print;exit}}')
        [ -z "$client_port" ] || break
        kill -0 "$tcp_listener";kill -0 "$tcp_server";[ "$(transport_now "$udp_binary")" -lt "$limit" ] || return 1;sleep .025
    done
    "$udp_binary" resolve "$control_host" "$client_port" >"$tcp_destination/tcp-client-address.next"
    mv "$tcp_destination/tcp-client-address.next" "$tcp_destination/tcp-client-address"
}
wait_file(){
    wait_ms=${3-15000}
    case $wait_ms in ''|*[!0-9]*|???????*) return 1;;esac
    [ "$wait_ms" -gt 0 ] && [ "$wait_ms" -le 300000 ] || return 1
    limit=$(($(transport_now "$udp_binary")+wait_ms))
    until [ -f "$1" ];do
        kill -0 "$2" || { [ -f "$1" ] && return 0;return 1; }
        [ "$(transport_now "$udp_binary")" -lt "$limit" ] || return 1;sleep .025
    done
}
