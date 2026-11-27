. "$LIB_DIR/native/datagram.sh"
udp_binary=$work/native;build_datagram "$udp_binary"
. "$ICE_ROOT/browser-resolve.sh"
. "$ICE_ROOT/browser-candidates.sh"
parse 'udp 1 UDP 2130706431 127.0.0.1 4567 typ host' \
 'active 1 tcp 1510000000 127.0.0.1 9 typ host tcptype active' \
 'passive 1 TCP 1500000000 127.0.0.1 4567 typ host tcptype passive' \
 'so 1 TCP 1490000000 ::1 4568 typ host tcptype so'
browser_resolve_plan
cat >"$work/expected" <<EOF
udp 2130706431 4:7f000001:4567:0 host
active 1510000000 4:7f000001:9:0 host active
passive 1500000000 4:7f000001:4567:0 host passive
so 1490000000 6:00000000000000000000000000000001:4568:0 host so
EOF
cmp "$root/resolved" "$work/expected";checks=$((checks+1))
ice_event(){ printf '%s\n' "$*" >>"$work/events";event=CANDIDATE; }
browser_candidates_resolved "$root/resolved"
awk '{print "remote 1 1",$3,$3,$2,$1,$4 ($5!=""?" "$5:"")}' "$work/expected" >"$work/want-events"
cmp "$work/events" "$work/want-events";checks=$((checks+1))
: >"$work/events";: >"$root/bases";id=0
while read -r foundation priority endpoint type tcp;do
 id=$((id+1));mkdir -p "$root/base$id/host"
 case $tcp in '') protocol=UDP;;*) protocol=TCP;;esac
 printf 'candidate:%s 1 %s %s 127.0.0.1 9 typ host%s\n' "$foundation" "$protocol" "$priority" "${tcp:+ tcptype $tcp}" >"$root/base$id/host/candidate"
 printf '%s %s %s %s%s\n' "$id" "$endpoint" "$priority" "$foundation" "${tcp:+ $tcp}" >>"$root/bases"
done <"$root/resolved"
browser_candidates_local "$root/bases"
sed 's/^remote /local /' "$work/want-events" >"$work/local-events"
cmp "$work/events" "$work/local-events";checks=$((checks+1))
(
 . "$LIB_DIR/core/children.sh"
 . "$ICE_ROOT/multi-helper.sh"
 mkfifo "$root/events";exec 5<>"$root/events"
 ice_multi_awk -v output="$root/output" -v ready="$root/ready" -f "$ICE_ROOT/multi-agent.awk" \
  <"$root/events" 5>&- >"$root/stdout" 2>"$root/error" &agent=$!
 trap 'stop_children "$agent";exec 5>&-' 0
 ice_event init 0 controlling 9000000000000000 abcd abcdefghijklmnopqrstuvwx efgh
 check "$event" READY 'real controller startup'
 browser_candidates_local "$root/bases"
 browser_candidates_resolved "$root/resolved"
 ice_event start 100
 check "$event $token" 'FORMED 3' 'real controller compatible UDP, active and SO pairs'
)
checks=$((checks+2))
. ./test/tcp-sdp-description.sh
