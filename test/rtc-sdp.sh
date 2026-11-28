set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
work=$(mktemp -d /tmp/webtorrent-sdp.XXXXXXXX)
trap 'rm -rf "$work"' 0
fail(){ printf 'FAIL: SDP %s\n' "$*" >&2;exit 1; }
make_sdp() {
    {
        printf 'v=0\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\n'
        printf 'a=ice-ufrag:abcd\na=ice-pwd:abcdefghijklmnopqrstuvwx\na=mid:0\n'
        [ "$1" = missing ] || printf 'a=sctp-port:%s\n' "$1"
        [ "$2" = missing ] || printf 'a=max-message-size:%s\n' "$2"
        printf 'a=candidate:local 1 UDP 2130706431 127.0.0.1 4567 typ host\n'
    } >"$work/input"
}
check_sdp() {
    dir=$work/$1;mkdir "$dir"
    if [ "$2" = reject ];then
        if awk -v dir="$dir" -f "$parser" "$work/input" >"$dir/plan";then fail "$1 accepted";fi
        for output in ufrag password mid sctp;do [ ! -e "$dir/$output" ] || fail "$1 published $output";done
    else
        awk -v dir="$dir" -f "$parser" "$work/input" >"$dir/plan" || fail "$1 rejected"
        [ -f "$dir/sctp" ] || fail "$1 omitted SCTP settings"
        [ "$(cat "$dir/sctp")" = "$2" ] || fail "$1 wrong settings"
        [ "$(cat "$dir/ufrag")" = abcd ] || fail "$1 lost ICE credentials"
    fi
    checks=$((checks+1))
}
parser=${RTC_SDP_PARSER-lib/rtc/browser-offer.awk};checks=0
make_sdp 5000 missing;check_sdp default '5000 65536'
for limit in 0 65536 65537 99999 100000;do
    make_sdp 5000 "$limit";check_sdp "clamp-$limit" '5000 65536'
done
for limit in 1 21 512 65535;do
    make_sdp 5000 "$limit";check_sdp "limit-$limit" "5000 $limit"
done
huge=$(awk 'BEGIN{for(i=1;i<=200;i++)printf "9"}')
make_sdp 5000 "$huge";check_sdp huge '5000 65536'
for port in 0 1 65535;do make_sdp "$port" 512;check_sdp "port-$port" "$port 512";done
for port in missing 65536 005000 -1 +1 1.5;do
    make_sdp "$port" missing;check_sdp "bad-port-$port" reject
done
for limit in '' 00 0512 -1 +1 1.5 '512 ' '512:1';do
    make_sdp 5000 "$limit";check_sdp "bad-limit-$checks" reject
done
make_sdp 5000 512
printf 'a=max-message-size:512\n' >>"$work/input";check_sdp duplicate-limit reject
make_sdp 5000 missing
printf 'a=sctp-port:5000\n' >>"$work/input";check_sdp duplicate-port reject
make_sdp 5000 missing
awk '/^m=/{print "a=max-message-size:512"}{print}' "$work/input" >"$work/next"
mv "$work/next" "$work/input";check_sdp session-limit reject
make_sdp 5000 512
awk '{printf "%s\r\n",$0}' "$work/input" >"$work/next"
mv "$work/next" "$work/input";check_sdp crlf '5000 512'
make_sdp 5000 512
awk '/^m=/{m=$0;next}/^a=ice-/{print;next}{if(m!=""){print m;m=""}print}' "$work/input" >"$work/next"
mv "$work/next" "$work/input";check_sdp session-ice '5000 512'
printf 'PASS: SDP ports, message limits, defaults, unbounded values, CRLF and atomic rejection (%s cases)\n' "$checks"
