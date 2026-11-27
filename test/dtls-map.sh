set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$ICE_ROOT/browser-wire.sh"
work=$(mktemp -d /tmp/webtorrent-dtls-map.XXXXXXXX)
trap 'rm -rf "$work"' 0
root=$work;udp_dir=$work/udp
mkdir "$udp_dir" "$root/wire-map"
packet(){
    awk -v kind="$1" -v epoch="$2" -v seq="$3" -v size="$4" -v version="${5-65277}" \
        -f lib/core/bytes.awk -f test/dtls-map-packet.awk >"$udp_dir/body"
}
prime(){
    rm -rf "$root/wire-map";mkdir "$root/wire-map"
    printf '\053\300\375\376' >"$root/dtls-info"
    packet 22 1 0 24;browser_wire_tick
    [ "$wire_id" -eq 0 ] && [ ! -f "$root/wire-map/failed" ]
    printf '1 32\n' >"$root/wire-map/1"
}
for mode in good gap replay length empty missing cipher metadata epoch malformed ordinal version bundled;do
    prime
    packet 23 1 1 56
    case $mode in
        good) ;;
        gap) packet 23 1 2 56 ;;
        replay) packet 23 1 0 56 ;;
        length) printf '1 33\n' >"$root/wire-map/1" ;;
        empty) packet 23 1 1 24 ;;
        ordinal) printf '65 32\n' >"$root/wire-map/1" ;;
        version) packet 23 1 1 56 65279 ;;
        bundled) cp "$udp_dir/body" "$work/record";cat "$work/record" >>"$udp_dir/body" ;;
        missing) rm "$root/wire-map/1" ;;
        cipher) printf '\000\000\375\376' >"$root/dtls-info" ;;
        metadata) printf '\053' >"$root/dtls-info" ;;
        epoch) packet 22 2 0 24 ;;
        malformed) printf x >"$root/wire-map/state" ;;
    esac
    cp "$udp_dir/body" "$work/unchanged"
    browser_wire_tick
    cmp "$udp_dir/body" "$work/unchanged"
    if [ "$mode" = good ];then
        [ "$wire_id" -eq 1 ] && [ "$wire_bytes" -eq 69 ]
        [ ! -f "$root/wire-map/1" ] && [ ! -f "$root/wire-map/failed" ]
    else
        [ -f "$root/wire-map/failed" ] && [ ! -f "$root/wire-map/result" ]
        packet 23 1 1 56;browser_wire_tick
        [ "$wire_id" -eq 0 ] && [ ! -f "$root/wire-map/result" ]
    fi
done
prime;packet 23 1 1 56;browser_wire_tick
printf '2 32\n' >"$root/wire-map/2"
printf '\054\300\375\376' >"$root/dtls-info"
packet 23 1 2 56;browser_wire_tick
[ -f "$root/wire-map/failed" ] && [ ! -f "$root/wire-map/result" ]
rm -rf "$root/wire-map";mkdir "$root/wire-map"
awk -v output="$work/output" -v wire_queue="$root/wire-map" \
    -f lib/rtc/channel.awk -f test/dtls-map-queue.awk /dev/null
[ "$(wc -c <"$work/output")" -eq 330 ]
printf 'PASS: proxy mapping, malformed states, cipher changes, lost records and safe forwarding fallback\n'
