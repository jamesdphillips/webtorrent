set -eu
LIB_DIR=${LIB_DIR-$PWD/lib};WS_ROOT=${WS_ROOT-$LIB_DIR/ws};export LIB_DIR WS_ROOT
. "$LIB_DIR/ws/live-session.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/core/children.sh"
peer_root=$1;WT_HASH=$2;WT_PEER=$3;WT_LEFT=$4;owner=$5
WSS_STOP_FILE=$peer_root/stop
WT_DOWN=0;WT_UP=0;WT_HANDLER=peer-receive.awk;WT_CLOCK=yes
WT_NATIVE_OFFERS=${WT_NATIVE_OFFERS-yes}
export WT_HASH WT_PEER WT_LEFT WT_DOWN WT_UP WT_HANDLER WT_CLOCK
jobs=;watcher=;client=;reader=;work=$peer_root/state;peer_online=no
peer_clean() {
	result=$?;trap '' INT HUP TERM
	stop_children "$watcher" $jobs
	wss_clean
	printf '%s\n' "$result" >"$peer_root/session.status"
}
case $owner in ''|*[!0-9]*) exit 1;;esac
[ "$owner" -gt 1 ]&&kill -0 "$owner"
trap peer_clean 0
trap 'exit 143' INT HUP TERM
(exec 7>&-;watch_parent "$owner" "$$") & watcher=$!
mkdir "$work"
. "$LIB_DIR/native/build-datagram.sh"
build_datagram "$peer_root/clock"
. "$WS_ROOT/endpoint.sh"
peer_url=${6-wss://tracker.openwebtorrent.com/}
wss_endpoint "$work" "$peer_url"
peer_emit() {
	[ "$peer_online" = yes ]||return 1
	WT_EVENT=$1;WT_SLOT=${2-};WT_NOW=$(transport_now "$work/pipe");export WT_EVENT WT_SLOT WT_NOW
	peer_progress||return 1
	wss_mask||return 1
	awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/utf8.awk" -f "$JSON_ROOT/parse.awk" \
		-f "$JSON_ROOT/string.awk" -f "$JSON_ROOT/quote.awk" -f "$WS_ROOT/state.awk" \
		-f "$WS_ROOT/send.awk" -f "$WS_ROOT/tracker-state.awk" -f "$WS_ROOT/tracker-message.awk" \
		-f "$WS_ROOT/tracker-send.awk" -f "$WS_ROOT/peer-send.awk" "$work/mask.bytes" >"$work/payload"||return 1
	wss_send
}
peer_transport_launch() {
	BROWSER_SIGNAL_ROLE=$peer_role "${ICE_PEER_SHELL:-dash}" "$LIB_DIR/rtc/peer-transport.sh" "$path" "$$" >"$path/owner.log" 2>&1 7>&- & peer_pid=$!
}
. "$WS_ROOT/peer-network.sh"
. "$WS_ROOT/peer-slots.sh"
. "$WS_ROOT/peer-schedule.sh"
. "$WS_ROOT/peer-close.sh"
. "$WS_ROOT/peer-reconnect.sh"
peer_connection_serial=0;peer_retry_delay=1000;peer_retry_due=0
peer_slots_open
while [ ! -f "$peer_root/stop" ];do
	peer_network_tick
	peer_reconnect_tick
	[ ! -f "$peer_root/stop" ]||break
	[ "$peer_online" != yes ]||peer_schedule_tick
	for slot in 1 2 3 4;do peer_slot_step "$slot";done
	sleep .025
done
trap '' INT HUP TERM
peer_slots_stop
if [ "$peer_online" = yes ];then
	peer_tracker_close
fi
