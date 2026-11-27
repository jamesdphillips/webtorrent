set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LIB_DIR ICE_ROOT LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
work=$(mktemp -d /tmp/webtorrent-turn-base.XXXXXXXX);server= peer= worker= alternate=
mkdir "$work/runtime"
for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk "$PWD/test/turn-fixture-"*.sh;do ln -s "$file" "$work/runtime/${file##*/}";done
ln -s "$PWD/test/turn-base-transfer.sh" "$work/runtime/turn-base-transfer.sh"
ICE_ROOT=$work/runtime
clean(){
    result=$?;trap '' INT HUP TERM;stop_children "$worker" "$peer" "$server" "$alternate"
    if [ "$result" = 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'TURN base files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
mkdir "$work/server" "$work/peer" "$work/config"
udp_binary=$work/udp;build_datagram "$udp_binary"
ln -s "$udp_binary" "$work/server/udp";ln -s "$udp_binary" "$work/peer/udp"
peer_shell=${ICE_PEER_SHELL-dash}
TURN_FIXTURE_MODE=transport "$peer_shell" "$ICE_ROOT/turn-fixture-server.sh" "$work/server" >"$work/server.log" 2>&1 &server=$!
"$peer_shell" "$ICE_ROOT/turn-fixture-peer.sh" "$work/peer" >"$work/peer.log" 2>&1 &peer=$!
wait_file(){
    limit=$(($(transport_now "$udp_binary")+15000))
    until [ -f "$1" ];do kill -0 "$2" || { [ -f "$1" ] && return 0;return 1; };[ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .025;done
}
wait_file "$work/server/ready" "$server";wait_file "$work/peer/peer-ready" "$peer"
relay_server=$work/server
if [ "${TURN_DF_TEST-support}" = redirect ];then
    relay_server=$work/alternate-server;mkdir "$relay_server"
    ln -s "$udp_binary" "$relay_server/udp"
    TURN_FIXTURE_MODE=transport TURN_DF_TEST=support "$peer_shell" "$ICE_ROOT/turn-fixture-server.sh" "$relay_server" >"$work/alternate.log" 2>&1 &alternate=$!
    wait_file "$relay_server/ready" "$alternate"
    od -An -v -tu1 "$relay_server/server-address" | awk -f "$ICE_ROOT/endpoint.awk" >"$work/server/alternate"
    : >"$work/server/reject-df"
fi
od -An -v -tu1 "$work/server/server-address" | awk -f "$ICE_ROOT/endpoint.awk" >"$work/config/server"
printf user >"$work/config/username";printf pass >"$work/config/password"
[ -z "${TURN_RELAY_FAMILY-}" ] || printf %s "$TURN_RELAY_FAMILY" >"$work/config/relay-family"
control_host=${TURN_FIXTURE_CONTROL_HOST-127.0.0.1}
ICE_REQUIRE_CONSENT=yes BASE_CONTROL_PRIORITY=yes "$peer_shell" "$ICE_ROOT/turn-base-worker.sh" "$work/base" "$control_host" 65535 test "$$" "$udp_binary" "$work/config" >"$work/worker.log" 2>&1 &worker=$!
. "$ICE_ROOT/turn-base-transfer.sh"
