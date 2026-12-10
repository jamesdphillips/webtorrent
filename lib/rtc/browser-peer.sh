set -eu
LIB_DIR=${LIB_DIR:?}
ICE_ROOT=${ICE_ROOT-$LIB_DIR/rtc}
BASE_CONTROL_PRIORITY=yes;export ICE_ROOT LIB_DIR BASE_CONTROL_PRIORITY
. "$LIB_DIR/ice/hosts.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/ice/packet.sh"
. "$ICE_ROOT/multi-helper.sh"
. "$ICE_ROOT/browser-tcp.sh"
. "$ICE_ROOT/dtls-role.sh"
. "$ICE_ROOT/browser-local.sh"
. "$ICE_ROOT/browser-remote.sh"
. "$ICE_ROOT/browser-turn-stop.sh"
root=$1;work=$root;udp_binary=$root/udp;peer_shell=${ICE_PEER_SHELL-dash}
signal_role=${BROWSER_SIGNAL_ROLE-answer}
case $signal_role in offer|answer) ;;*) exit 1;;esac
CHANNEL_APP_MODE=${CHANNEL_APP_MODE-probe};export CHANNEL_APP_MODE
if [ "${BROWSER_CONSENT-yes}" = yes ];then ICE_REQUIRE_CONSENT=yes;export ICE_REQUIRE_CONSENT;fi
jobs= agent= agent_guard= client= dtls_guard=
. "$ICE_ROOT/browser-peer-clean.sh"
trap browser_peer_clean 0
trap 'exit 143' INT HUP TERM
build_datagram "$udp_binary"
if [ "${BROWSER_DTLS:-no}" = yes ];then
	if [ -n "${BROWSER_DTLS_BINARY-}" ];then [ -x "$BROWSER_DTLS_BINARY" ];cp "$BROWSER_DTLS_BINARY" "$root/client"
	else . "$LIB_DIR/native/build-transport.sh";build_transport "$root/client";fi
fi
if [ "$signal_role" = answer ];then
 media_status=0;browser_media_initial offer||media_status=$?
 [ "$media_status" != 0 ]||exit 0
 browser_remote_read offer
else mid=0;fi
browser_local_open
browser_tcp_open
ice_role=controlled
[ "$signal_role" != offer ]||ice_role=controlling
mkfifo "$root/events";exec 5<>"$root/events"
ice_audit=;[ "${BROWSER_ICE_AUDIT-no}" != yes ]||ice_audit=$root/events.audit
ice_multi_awk -v output="$root/output" -v ready="$root/ready" -v audit="$ice_audit" -f "$ICE_ROOT/multi-agent.awk" < "$root/events" 5>&- 2> "$root/agent.error" & agent=$!
(exec 5>&-;watch_parent "$$" "$agent") & agent_guard=$!
ice_event init-local "$(transport_now "$udp_binary")" "$ice_role" "$own_tie" "$own_ufrag" "$own_password"
[ "$event" = READY ]
. "$ICE_ROOT/browser-candidates.sh"
browser_candidates_local "$root/bases"
. "$ICE_ROOT/browser-receive-open.sh"
browser_early=yes
if [ "$signal_role" = offer ];then
 . "$ICE_ROOT/browser-description.sh";browser_description offer
 browser_remote_wait;[ ! -f "$root/media-rejected" ]||exit 0
fi
read -r remote_lite <"$root/ice-lite"
ice_event peer "$remote_ufrag" "$remote_lite";[ "$event" = PEER ]
. "$ICE_ROOT/browser-resolve.sh"
resolver=
browser_resolve_plan
browser_candidates_resolved "$root/resolved"
browser_candidates_start
browser_early=no
if [ "$signal_role" = answer ];then . "$ICE_ROOT/browser-answer.sh";fi
if [ "${BROWSER_WAIT_START:-no}" = yes ];then
	tries=0
	until [ -f "$root/start" ];do tries=$((tries+1));[ "$tries" -lt 1800 ];kill -0 "$agent";sleep .05;done
fi
. "$ICE_ROOT/browser-loop.sh"
