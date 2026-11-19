. "$(dirname "$0")/stun-fixture.sh"
. lib/core/frame.sh
password=VOkJxbRl1RmTxUk/WvJxBt
sed -n '1p' "$work/vectors" | awk '{ for (i=2; i<=NF; i++) printf "%c",$i }' >"$work/payload"
frame_wrap "$work"
cat "$work/header" "$work/payload" >"$work/input"
dash bin/webtorrent-stun-reply evtj:h6vY "$password" 192.0.2.1 32853 <"$work/payload" >"$work/reply"
printf '\100\000\000\000' >"$work/network.expected"
cat "$work/reply" >>"$work/network.expected"
# Invalid STUN, an unused class, and two DTLS-class datagrams in one stream.
printf '\001\000\000\000\000\001\000\000\000\023' >>"$work/input"
printf '\005\000\000\000\026\000\377\012\015\001\000\000\000\077' >"$work/dtls.expected"
cat "$work/dtls.expected" >>"$work/input"
mkfifo "$work/network.in" "$work/dtls.in"
exec 8<>"$work/network.in" 9<>"$work/dtls.in"
cat <"$work/network.in" >"$work/network.out" 8>&- 9>&- & network=$!
cat <"$work/dtls.in" >"$work/dtls.out" 8>&- 9>&- & dtls=$!
route_clean() {
    for pid in "$network" "$dtls"; do
        [ -n "$pid" ] || continue
        kill "$pid" 2>/dev/null || :
        wait "$pid" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap route_clean 0
dash bin/webtorrent-udp-route in "$work/network.in" "$work/send.lock" "$work/dtls.in" \
    evtj:h6vY "$password" 192.0.2.1 32853 <"$work/input" 8>&- 9>&-
exec 8>&- 9>&-
wait "$network"
wait "$dtls"
network= dtls=
cmp "$work/network.expected" "$work/network.out"
cmp "$work/dtls.expected" "$work/dtls.out"
# The outbound router uses the same complete-frame lock.
exec 8<>"$work/network.in"
cat <"$work/network.in" >"$work/forwarded" 8>&- & network=$!
dash bin/webtorrent-udp-route out "$work/network.in" "$work/send.lock" <"$work/dtls.out" 8>&-
exec 8>&-
wait "$network"; network=
cmp "$work/dtls.expected" "$work/forwarded"
# Concurrent writers must not interleave header/body pairs beyond PIPE_BUF.
for tag in 21 22; do
    awk -v tag="$tag" 'BEGIN {
        printf "%c%c%c%c%c",160,15,0,0,tag
        for (i=1; i<4000; i++) printf "%c",tag
    }' >"$work/large.$tag"
done
exec 8<>"$work/network.in"
cat <"$work/network.in" >"$work/concurrent" 8>&- & network=$!
dash bin/webtorrent-udp-route out "$work/network.in" "$work/send.lock" <"$work/large.21" 8>&- & first=$!
dash bin/webtorrent-udp-route out "$work/network.in" "$work/send.lock" <"$work/large.22" 8>&- & second=$!
wait "$first"
wait "$second"
exec 8>&-
wait "$network"; network=
cat "$work/large.21" "$work/large.22" >"$work/order1"
cat "$work/large.22" "$work/large.21" >"$work/order2"
cmp -s "$work/order1" "$work/concurrent" || cmp "$work/order2" "$work/concurrent"
for bytes in '\000\000\000\000' '\004\000' '\004\000\000\000abc' '\001\020\000\000'; do
    status=0
    printf '%b' "$bytes" | dash bin/webtorrent-udp-route out "$work/bad.out" "$work/send.lock" || status=$?
    [ "$status" -eq 2 ] || exit 1
done
printf 'PASS: mixed STUN/DTLS routing, authenticated reply, binary framing, bad input\n'
