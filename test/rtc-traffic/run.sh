# Native duplex application traffic across an ICE restart.
set -eu
LC_ALL=C;export LC_ALL
project=${RTC_PROJECT-$(pwd)};cd "$project"
TRAFFIC_ROOT=${TRAFFIC_ROOT-$(cd "$(dirname "$0")"&&pwd)}
case ${RTC_TRAFFIC_NEW_LIMIT-} in '') ;;0*|*[!0-9]*) exit 2;;*) [ "$RTC_TRAFFIC_NEW_LIMIT" -le 65536 ]||exit 2;;esac
LIB_DIR=$project/lib;PROJECT_TEST_ROOT=$project/test;export LIB_DIR PROJECT_TEST_ROOT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
base=$(mktemp -d /private/tmp/webtorrent-restart-traffic.XXXXXXXX)
left=;right=;guard=
clean(){
 result=$?;trap '' HUP INT TERM USR2
 stop_children "$guard" "$left" "$right"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"
 else printf 'Restart traffic files: %s\n' "$base" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
trap 'exit 124' USR2
mkdir "$base/a" "$base/b" "$base/runtime" "$base/check"
for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk;do ln -s "$file" "$base/runtime/${file##*/}";done
. "$project/test/rtc-traffic/server-trace.sh"
traffic_server_trace_install
rm "$base/runtime/browser-local.sh"
RTC_TRAFFIC_CARRIER=${RTC_TRAFFIC_CARRIER-tcp}
case $RTC_TRAFFIC_CARRIER in tcp) local_fixture=rtc-tcp-local;;mixed) local_fixture=rtc-mixed-local;;udp) local_fixture=rtc-loopback-local;;*) exit 2;;esac
cp "$project/test/$local_fixture.sh" "$base/runtime/browser-local.sh"
ICE_ROOT=$base/runtime;peer_shell=$(command -v "${RTC_METADATA_SHELL-dash}")
ICE_PEER_SHELL=$peer_shell;BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=
CHANNEL_APP_MODE=general;BROWSER_DTLS=yes;CHANNEL_WAIT_DTLS=yes;BROWSER_WAIT_START=yes;ICE_NOMINATION_POLICY=single
export ICE_ROOT ICE_PEER_SHELL BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG CHANNEL_APP_MODE BROWSER_DTLS CHANNEL_WAIT_DTLS BROWSER_WAIT_START ICE_NOMINATION_POLICY
build_datagram "$base/clock"
: >"$base/empty"
for side in a b;do printf '0\n' >"$base/$side/request";printf '1\n' >"$base/$side/notice";done
(
 trap - 0
 nap=;trap 'stop_children "$nap"' 0;trap 'exit 143' HUP INT TERM
 sleep 300 &nap=$!;wait "$nap"||exit
 kill -USR2 "$$"
) &guard=$!
. "$TRAFFIC_ROOT/io.sh"
. "$project/test/rtc-tcp-restart.sh"
. "$project/test/rtc-tcp-path.sh"
. "$project/test/rtc-mixed-path.sh"
contact=$base/a;answer=$base/b;tracker=$base/check;rtc_phase=traffic
port_offer=${CHANNEL_LOCAL_PORT-5000};port_answer=$port_offer
case ${RTC_PORT_INITIAL_ZERO-} in '') ;;offer) port_offer=0;;answer) port_answer=0;;*) exit 2;;esac
set -- "$ICE_ROOT/browser-peer.sh" "$contact"
[ "${RTC_TRAFFIC_STREAM-no}" != yes ]||set -- "$ICE_ROOT/peer-transport.sh" "$contact" "$$"
CHANNEL_LOCAL_PORT=$port_offer BROWSER_SIGNAL_ROLE=offer "$peer_shell" "$@" >"$base/a.log" 2>&1 &left=$!
traffic_wait "$contact/offer-ready"
cp "$contact/offer.sdp" "$answer/offer.sdp"
set -- "$ICE_ROOT/browser-peer.sh" "$answer"
[ "${RTC_TRAFFIC_STREAM-no}" != yes ]||set -- "$ICE_ROOT/peer-transport.sh" "$answer" "$$"
CHANNEL_LOCAL_PORT=$port_answer BROWSER_SIGNAL_ROLE=answer "$peer_shell" "$@" >"$base/b.log" 2>&1 &right=$!
traffic_wait "$answer/answer-ready"
cp "$answer/answer.sdp" "$contact/answer.sdp"
: >"$contact/remote-answer-ready"
: >"$contact/start";: >"$answer/start"
client=$left;answerer=$right;work=$base
. "$TRAFFIC_ROOT/exchange.sh"
