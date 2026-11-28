set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d /private/tmp/webtorrent-lite-sdp.XXXXXXXX)
trap 'rm -rf "$work"' 0
checks=0
for mode in full lite duplicate media value trailing;do
 checks=$((checks+1));mkdir "$work/$mode"
 {
  printf 'v=0\n'
  case $mode in lite) printf 'a=ice-lite\n';;duplicate) printf 'a=ice-lite\na=ice-lite\n';;value) printf 'a=ice-lite:yes\n';;trailing) printf 'a=ice-lite extra\n';;esac
  printf 'm=application 9 UDP/DTLS/SCTP webrtc-datachannel\n'
  [ "$mode" != media ]||printf 'a=ice-lite\n'
  printf 'a=ice-ufrag:abcd\na=ice-pwd:abcdefghijklmnopqrstuvwx\na=mid:0\na=sctp-port:5000\n'
  printf 'a=candidate:local 1 UDP 2130706431 127.0.0.1 4567 typ host\n'
 } >"$work/input"
 status=0;awk -v dir="$work/$mode" -f lib/rtc/browser-offer.awk "$work/input" >"$work/plan"||status=$?
 case $mode in
  full|lite)
   [ "$status" = 0 ]
   expected=0;[ "$mode" != lite ]||expected=1
   [ "$(cat "$work/$mode/ice-lite")" = "$expected" ];[ -s "$work/plan" ];;
  *) [ "$status" != 0 ];[ ! -s "$work/plan" ];[ ! -e "$work/$mode/ice-lite" ];;
 esac
done
printf 'PASS: session-only ICE-Lite flag, full default and atomic malformed/duplicate rejection (%s checks)\n' "$checks"
