set -eu
LIB_DIR=${LIB_DIR:?}
ICE_ROOT=${ICE_ROOT-$LIB_DIR/rtc};export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/transport-stream.sh"
. "$ICE_ROOT/transport-drain.sh"
root=$1;owner=$2;peer_shell=${ICE_PEER_SHELL-dash}
browser=;stream=;watcher=;drain=;phase=setup
transport_clean() {
	result=$?;trap '' INT HUP TERM
	stop_children "$watcher" "$stream" "$drain" "$browser"
	exec 3>&- 4<&-
	printf '%s\n' "$result" >"$root/owner.status"
	printf '%s\n' "$phase" >"$root/owner.phase"
}
trap transport_clean 0
trap 'exit 143' INT HUP TERM
case $owner in ''|*[!0-9]*) exit 1;;esac
[ "$owner" -gt 1 ]&&kill -0 "$owner"
watch_parent "$owner" "$$" & watcher=$!
transport_pipes_open
CHANNEL_APP_MODE=general BROWSER_DTLS=yes CHANNEL_WAIT_DTLS=yes ICE_NOMINATION_POLICY=single \
	"$peer_shell" "$ICE_ROOT/browser-peer.sh" "$root" >"$root/transport.log" 2>&1 3>&- 4<&- & browser=$!
build_datagram "$root/udp";deadline=$(($(transport_now "$root/udp")+50000))
phase=answer
while [ ! -f "$root/channel-established" ]||{ [ "${BROWSER_SIGNAL_ROLE-answer}" = answer ]&&[ ! -f "$root/messages/0.ready" ]; };do
	[ ! -f "$root/release" ]||exit 0
	transport_setup_tick;transport_alive "$browser" browser||{ transport_setup_tick;exit 1; };sleep .025
done
phase=stream
stream_role=accept
if [ "${BROWSER_SIGNAL_ROLE-answer}" = offer ];then
	read -r dtls_client <"$root/dtls-client";sid=0
	case $dtls_client in yes) ;;no) sid=1;;*) exit 1;;esac
	stream_role=open
else
	read -r serial type sid ignored <"$root/messages/0.meta"
	[ "$serial" -eq 1 ]&&[ "$type" = OPEN ]
fi
transport_stream_start "$stream_role" "$sid" "$browser"
until [ -f "$root/stream/ready" ];do
	[ ! -f "$root/release" ]||exit 0
	[ "$(transport_now "$root/udp")" -lt "$deadline" ];kill -0 "$stream";sleep .01
done
printf '%s\n' "$stream" >"$root/stream.owner"
: >"$root/transport.ready"
phase=connected
while [ ! -f "$root/release" ]&&[ ! -f "$root/channel.shutdown" ];do transport_media_tick;transport_alive "$browser" browser&&transport_alive "$stream" stream||{ transport_media_tick;exit 1; };sleep .025;done
transport_media_tick
close_mode=remote;[ ! -f "$root/release" ]||close_mode=local
transport_stream_release "$close_mode"
transport_dtls_drain
: >"$root/stop";wait "$browser";browser=
