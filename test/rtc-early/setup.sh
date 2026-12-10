set -eu
project=${RTC_PROJECT-$PWD}
early_host=${RTC_EARLY_HOST-127.0.0.1}
case $early_host in
 127.0.0.1) expect_family=4;expect_hex=7f000001;;
 ::1) expect_family=6;expect_hex=00000000000000000000000000000001;;
 *) exit 2;;
esac
if [ "${RTC_EARLY_CARRIER-udp}" = relay ]&&[ "$early_host" != 127.0.0.1 ];then exit 2;fi
RTC_EARLY_HOST=$early_host;RTC_TCP_HOST=$early_host;export RTC_EARLY_HOST RTC_TCP_HOST
LIB_DIR=$project/lib;export LIB_DIR
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/datagram.sh"
work=$(mktemp -d /private/tmp/webtorrent-early.XXXXXXXX)
left=;right=;probe_job=;turn_job=;udp_pid=;udp_reader=
early_clean(){
 result=$?;trap '' HUP INT TERM
 stop_children "$left" "$right" "$probe_job" "$turn_job";udp_close
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'early result=%s files=%s\n' "$result" "$work";fi
}
trap early_clean 0
trap 'exit 143' HUP INT TERM
mkdir "$work/a" "$work/b" "$work/runtime"
printf '%s\n' "$early_host" >"$work/early-host"
: >"$work/capture"
for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk;do ln -s "$file" "$work/runtime/${file##*/}";done
rm "$work/runtime/browser-local.sh"
if [ "${RTC_EARLY_CARRIER-udp}" != tcp ];then
 cp "$EARLY_ROOT/udp-local.sh" "$work/runtime/browser-local.sh";answer_hold=yes
else
 cp "$project/test/rtc-tcp-local.sh" "$work/runtime/browser-local.sh"
 rm "$work/runtime/browser-loop.sh";cp "$EARLY_ROOT/tcp-hold.sh" "$work/runtime/browser-loop.sh";answer_hold=no
fi
ICE_ROOT=$work/runtime;peer_shell=${RTC_EARLY_SHELL-dash}
ICE_PEER_SHELL=$peer_shell;BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=
BROWSER_DTLS=no;BROWSER_CONSENT=no;BROWSER_ICE_TCP=no
BROWSER_ICE_AUDIT=yes;export BROWSER_ICE_AUDIT
export ICE_ROOT ICE_PEER_SHELL BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG BROWSER_DTLS BROWSER_CONSENT BROWSER_ICE_TCP
. "$ICE_ROOT/multi-helper.sh"
udp_binary=$work/udp;build_datagram "$udp_binary"
early_wait(){
 limit=$(($(transport_now "$udp_binary")+30000))
 until [ -f "$1" ];do
  kill -0 "$2";[ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .025
 done
}
if [ "${RTC_EARLY_CARRIER-udp}" = relay ];then . "$EARLY_ROOT/relay.sh";early_relay_prepare;fi
BROWSER_SIGNAL_ROLE=offer "$peer_shell" "$ICE_ROOT/browser-peer.sh" "$work/a" >"$work/a.log" 2>&1 &left=$!
early_wait "$work/a/offer-ready" "$left"
cp "$work/a/offer.sdp" "$work/b/offer.sdp"
BROWSER_SIGNAL_ROLE=answer BROWSER_WAIT_START=$answer_hold "$peer_shell" "$ICE_ROOT/browser-peer.sh" "$work/b" >"$work/b.log" 2>&1 &right=$!
early_wait "$work/b/answer-ready" "$right"
a_ufrag=$(sed -n 's/^a=ice-ufrag://p' "$work/a/offer.sdp")
a_password=$(sed -n 's/^a=ice-pwd://p' "$work/a/offer.sdp")
b_ufrag=$(sed -n 's/^a=ice-ufrag://p' "$work/b/answer.sdp")
. "$EARLY_ROOT/carrier.sh";early_carrier_open
if [ "${RTC_EARLY_CARRIER-udp}" = relay ];then early_relay_prewarm;fi
STUN_WIRE_ROOT=$project/test/stun-wire
. "$STUN_WIRE_ROOT/sign.sh"
