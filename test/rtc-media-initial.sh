set -eu
cd "$(dirname "$0")/.."
project=${RTC_PROJECT-$PWD}
LIB_DIR=$project/lib;export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
base=$(mktemp -d /private/tmp/webtorrent-media-initial.XXXXXXXX)
job=
clean(){ result=$?;stop_children "$job";printf '%s %s\n' "$result" "$base"; }
trap clean 0
mkdir "$base/runtime" "$base/peer"
for file in "$LIB_DIR/rtc/"*.sh "$LIB_DIR/rtc/"*.awk;do ln -s "$file" "$base/runtime/${file##*/}";done
rm "$base/runtime/browser-local.sh"
carrier=${RTC_TRAFFIC_CARRIER-tcp};fixture=rtc-tcp-local
[ "$carrier" != udp ]||fixture=rtc-loopback-local
cp "$project/test/$fixture.sh" "$base/runtime/browser-local.sh"
ICE_ROOT=$base/runtime;peer_shell=${RTC_METADATA_SHELL-dash}
ICE_PEER_SHELL=$peer_shell;BROWSER_STUN_ENDPOINTS=;BROWSER_TURN_CONFIG=
BROWSER_DTLS=yes;CHANNEL_APP_MODE=general
export ICE_ROOT ICE_PEER_SHELL BROWSER_STUN_ENDPOINTS BROWSER_TURN_CONFIG BROWSER_DTLS CHANNEL_APP_MODE
root=$base/peer
build_datagram "$base/clock"
minimal(){
 printf 'v=0\no=- 2 1 IN IP4 0.0.0.0\ns=-\nt=0 0\nm=application 0 UDP/DTLS/SCTP webrtc-datachannel\n'
}
role=${RTC_MEDIA_INITIAL-offer};signal_role=answer
if [ "$role" = offer ];then minimal >"$root/offer.sdp";else signal_role=offer;fi
set -- "$ICE_ROOT/browser-peer.sh" "$root"
[ "${RTC_TRAFFIC_STREAM-no}" != yes ]||set -- "$ICE_ROOT/peer-transport.sh" "$root" "$$"
BROWSER_SIGNAL_ROLE=$signal_role "$peer_shell" "$@" >"$base/peer.log" 2>&1 &job=$!
limit=$(($(transport_now "$base/clock")+30000))
if [ "$role" = answer ];then
 until [ -f "$root/offer-ready" ];do kill -0 "$job";[ "$(transport_now "$base/clock")" -lt "$limit" ];sleep .02;done
 minimal >"$root/answer.sdp";: >"$root/remote-answer-ready"
fi
until ! kill -0 "$job" 2>/dev/null;do [ "$(transport_now "$base/clock")" -lt "$limit" ];sleep .02;done
status=0;wait "$job"||status=$?;job=
expected=0;[ "${RTC_TRAFFIC_STREAM-no}" != yes ]||expected=1
[ "$status" = "$expected" ]
[ -f "$root/media-closed" ];[ ! -f "$root/dtls-started" ];[ ! -f "$root/events.audit" ];[ ! -f "$root/channel.ready" ]
if [ "$role" = offer ];then
 grep -q '^m=application 0 ' "$root/answer.sdp"
 [ ! -f "$root/bases" ]
else
 [ -s "$root/bases" ]
fi
if [ "$expected" = 1 ];then
 grep -q '^webtorrent: SDP media stream is rejected$' "$base/peer.log"
 [ "$(cat "$root/owner.status")" = 1 ]
fi
find "$root" -type f \( -name owner-pid -o -name worker-pid -o -name actors \) >"$base/pid-files"
while read -r file;do
 while read -r actor;do
  case $actor in ''|*[!0-9]*) exit 1;;esac
  if kill -0 "$actor" 2>/dev/null;then exit 1;fi
 done <"$file"
done <"$base/pid-files"
printf 'PASS: initial media %s rejection, %s/%s, stream=%s; no ICE or DTLS starts and gathered owners retire\n' "$role" "$peer_shell" "$carrier" "${RTC_TRAFFIC_STREAM-no}"
