set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/.."
work=$(mktemp -d /private/tmp/webtorrent-tcp-sdp.XXXXXXXX)
trap 'rm -rf "$work"' 0
ICE_ROOT=$PWD/lib/rtc;LIB_DIR=$PWD/lib;export ICE_ROOT LIB_DIR
checks=0
check(){ checks=$((checks+1));[ "$1" = "$2" ]||{ printf 'FAIL: %s: %s != %s\n' "$3" "$1" "$2" >&2;exit 1; }; }
sdp(){
 printf 'v=0\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\n'
 printf 'a=ice-ufrag:abcd\na=ice-pwd:abcdefghijklmnopqrstuvwx\na=mid:0\na=sctp-port:5000\n'
 printf 'a=candidate:%s\n' "$@"
}
parse(){
 root=$work/case$checks;mkdir "$root"
 sdp "$@" >"$root/input"
 awk -v dir="$root" -f "$ICE_ROOT/browser-offer.awk" "$root/input" >"$root/remote-plan"
}
reject(){
 if parse "$@";then check accepted rejected 'invalid TCP candidate';fi
 for item in sctp ufrag password mid;do check "$(test -e "$root/$item"&&printf yes||printf no)" no 'atomic rejection';done
 check "$(wc -c <"$root/remote-plan"|tr -d ' ')" 0 'no partial candidates'
}
parse 'udp 1 UDP 2130706431 127.0.0.1 4567 typ host'
check "$(cat "$root/remote-plan")" 'udp 2130706431 127.0.0.1 4567 host' 'legacy UDP row'
for role in active passive so;do
 port=4567;[ "$role" != active ]||port=9
 parse "tcp 1 TCP 1510000000 ::1 $port typ host generation 0 tcptype $role network-id 1"
 check "$(cat "$root/remote-plan")" "tcp 1510000000 ::1 $port host $role" 'TCP role retained'
done
for tail in '' 'tcptype' 'tcptype invalid' 'tcptype Active' 'tcptype active tcptype passive' 'tcptype passive extra';do
 reject "tcp 1 TCP 1510000000 127.0.0.1 9 typ host $tail"
done
reject 'tcp 1 TCP 1510000000 127.0.0.1 4567 typ host tcptype active'
reject 'tcp 1 TCP 15e8 127.0.0.1 9 typ host tcptype active'
reject 'tcp 1 TCP 1510000000 127.0.0.1 9 wrong host tcptype active'
reject 'udp 1 UDP 2130706431 127.0.0.1 4567 typ host tcptype passive'
. ./test/tcp-sdp-chain.sh
printf 'PASS: TCP SDP parsing, resolution, registration, defaults and restart aliases (%s checks)\n' "$checks"
