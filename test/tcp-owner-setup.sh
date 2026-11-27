set -eu
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. ./test/listen-port.sh
native=$(mktemp -d /private/tmp/webtorrent-tcp-owner-wire.XXXXXXXX)
listener= active=
native_clean(){
 result=${1-$?};trap '' HUP INT TERM
 [ -z "$active" ]||{ : >"$native/a$round/stop";stop_children "$active"; }
 stop_children "$listener"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$native"
 else printf 'TCP owner files: %s\n' "$native" >&2;fi
}
if [ "${TCP_OWNER_EMBEDDED-no}" != yes ];then
 trap native_clean 0
 trap 'exit 143' HUP INT TERM
fi
udp_binary=$native/clock;build_datagram "$udp_binary"
printf '%s\n' "$udp_binary" >"$native/binary";printf '%s\n' "$$" >"$native/parent"
host=${TCP_OWNER_HOST-127.0.0.1};case $host in 127.0.0.1|::1) ;;*) exit 1;;esac
"$udp_binary" resolve "$host" 0 >"$native/bind"
peer_shell=$(command -v "${ICE_PEER_SHELL-dash}")
"$udp_binary" listen bind "$peer_shell" test/tcp-owner-listener.sh "$native" \
 <"$native/bind" 5>&- 8>&- 9>&- >"$native/listener.log" 2>"$native/listener.err" &listener=$!
test_listen_port "$listener" "$native/port";read -r port <"$native/port"
"$udp_binary" resolve "$host" "$port" >"$native/server.address"
native_wait(){
 wait_path=$1;wait_pid=$2;wait_limit=$(($(transport_now "$udp_binary")+15000))
 until [ -f "$wait_path" ];do
  kill -0 "$wait_pid" 2>/dev/null||{ [ -f "$wait_path" ]&&return 0;return 1; }
  [ "$(transport_now "$udp_binary")" -lt "$wait_limit" ]||return 1;sleep .025
 done
}
native_open(){
 round=$1;mkdir "$native/a$round";cp "$native/server.address" "$native/a$round/server.address"
 "$peer_shell" "$ICE_ROOT/tcp-active-owner.sh" "$native/a$round" "$host" "$port" "$host" "$$" "$udp_binary" \
 5>&- 8>&- 9>&- >"$native/a$round.log" 2>&1 &active=$!
 native_wait "$native/a$round/ready" "$active"
 native_wait "$native/b$round/process" "$listener";read -r passive <"$native/b$round/process"
 native_wait "$native/b$round/ready" "$passive"
 cmp "$native/a$round/local.address" "$native/b$round/peer.address"
 cmp "$native/a$round/peer.address" "$native/b$round/local.address"
}
native_close(){
 : >"$native/a$round/stop";wait "$active";active=
 native_wait "$native/b$round/owner.status" "$listener"
 [ "$(cat "$native/a$round/owner.status")" = 0 ]&&[ "$(cat "$native/b$round/owner.status")" = 0 ]
 [ -f "$native/b$round/ended" ]
}
