set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
ICE_ROOT=$PWD/lib/rtc;BROWSER_DTLS=no
. "$ICE_ROOT/browser-remote.sh"
work=$(mktemp -d /tmp/webtorrent-sdp-zero.XXXXXXXX)
trap 'rm -rf "$work"' 0
checks=0
zero_case() {
 kind=$1;CHANNEL_LOCAL_PORT=$2;peer=$3;expected=$4
 checks=$((checks+1));root=$work/$checks;mkdir "$root"
 {
  printf 'v=0\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\n'
  printf 'a=ice-ufrag:abcd\na=ice-pwd:abcdefghijklmnopqrstuvwx\na=mid:0\na=sctp-port:%s\n' "$peer"
  printf 'a=candidate:local 1 UDP 2130706431 127.0.0.1 4567 typ host\n'
 } >"$root/$kind.sdp"
 CHANNEL_WAIT_DTLS=no
 status=0;browser_remote_read "$kind"||status=$?
 if [ "$expected" = reject ];then
  [ "$status" != 0 ]&&[ ! -f "$root/dtls-client" ]||return 1
 else
  [ "$status" = 0 ]&&[ -f "$root/dtls-client" ]||return 1
  [ "$(cat "$root/sctp")" = "$peer 65536" ]||return 1
  if [ "$expected" = disabled ];then
   [ "$CHANNEL_LOCAL_PORT" = 0 ]&&[ "$CHANNEL_WAIT_DTLS" = yes ]&&[ -f "$root/sctp-disabled" ]||return 1
  else
   [ "$CHANNEL_LOCAL_PORT" = 5000 ]&&[ "$CHANNEL_WAIT_DTLS" = no ]&&[ ! -f "$root/sctp-disabled" ]||return 1
  fi
 fi
}
zero_case offer 5000 0 disabled
zero_case offer 0 5000 disabled
zero_case answer 0 0 disabled
zero_case answer 5000 0 disabled
zero_case answer 0 5000 reject
zero_case answer 5000 5000 active
printf 'PASS: initial zero offers/answers, reciprocal zero, invalid positive answer and unchanged active settings (%s cases)\n' "$checks"
