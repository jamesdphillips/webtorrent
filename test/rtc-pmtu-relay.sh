set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$ICE_ROOT/agent-helper.sh"
. "$ICE_ROOT/browser-pmtu.sh"
. "$ICE_ROOT/turn-session.sh"
. ./test/rtc-pmtu-relay-wire.sh
work=$(mktemp -d /private/tmp/webtorrent-relay-route.XXXXXXXX)
trap 'rm -rf "$work"' 0
root=$work;channel=test;udp_binary=$work/native
mkdir "$root/base1" "$root/base1/session" "$root/wire-map"
: >"$root/base1/optional";: >"$root/channel-established"
transport_now(){ printf '5\n'; }
channel_event(){ printf '%s\n' "$*" >>"$root/events"; }
build_datagram "$udp_binary";profiles=0
for mode in udp tcp tls;do
 for server_family in 4 6;do
  server_host=127.0.0.1;[ "$server_family" != 6 ]||server_host=::1
  "$udp_binary" resolve "$server_host" 2000 >"$root/base1/session/server"
  for peer_family in 4 6;do
   endpoint=4:7f000001:1000:0;peer_host=127.0.0.1
   if [ "$peer_family" = 6 ];then endpoint=6:00000000000000000000000000000001:1000:0;peer_host=::1;fi
   printf '1 %s\n' "$endpoint" >"$root/bases"
   "$udp_binary" resolve "$peer_host" 1000 >"$root/dtls-remote"
   printf '%s\n' "$mode" >"$root/base1/transport"
   for capability in 0 1;do
    rm -f "$root/base1/session/df"
    [ "$capability" = 0 ]||udp_df "$root/base1/session/server" "$root/base1/session/df"
    route_host=preserved;route_port=preserved
    browser_pmtu_route "$endpoint" "$peer_host" "$endpoint"
    [ "$route_host:$route_port" = preserved:preserved ]
    expected_df=0
    case $mode:$server_family:$peer_family:$capability in
     udp:4:4:1|tcp:4:4:1|tls:4:4:1|tcp:6:6:1|tls:6:6:1) expected_df=1;;
    esac
    [ "$pmtu_df:$pmtu_max" = "$expected_df:2048" ]
    case $mode:$server_family:$peer_family in
     udp:4:4) expected='460 1084 79';;udp:4:6) expected='448 1072 91';;
     udp:6:4) expected='440 1064 99';;udp:6:6) expected='428 1052 111';;
     *:4) expected='508 1132 28';;*:6) expected='488 1112 48';;
    esac
    [ "$pmtu_min $pmtu_base $pmtu_overhead" = "$expected" ]
    : >"$root/events";browser_pmtu_tick
    grep -qx "pmtu-path 5 $pmtu_epoch $pmtu_min $pmtu_base 2048" "$root/events"
    if [ "$expected_df" = 0 ];then [ "$(tail -1 "$root/events")" = 'pmtu-off 5' ];fi
    relay_wire_check
    [ "$expected_df" = 0 ]||relay_wire_check 2048
    profiles=$((profiles+1))
   done
  done
 done
done
selected_endpoint=$endpoint
. "$ICE_ROOT/browser-candidates.sh"
ice_event(){ event=CANDIDATE; }
printf 'f 1 %s relay\n' "$selected_endpoint" >"$work/resolved"
browser_candidates_resolved "$work/resolved"
browser_pmtu_route "$selected_endpoint" "$peer_host" "$selected_endpoint"
[ "$pmtu_df" = 0 ]
scoped=6:fe800000000000000000000000000001:1000:0
printf 'f 1 %s relay\n' "$scoped" >"$work/resolved"
browser_candidates_resolved "$work/resolved"
browser_pmtu_route "$selected_endpoint" "$peer_host" "${scoped%:*}:9"
[ "$pmtu_df" = 0 ]
browser_pmtu_route "$selected_endpoint" "$peer_host" 6:fe800000000000000000000000000001:1001:9
[ "$pmtu_df" = 1 ]
printf 'f 1 %s host\n' "$selected_endpoint" >"$work/resolved"
browser_candidates_resolved "$work/resolved"
browser_pmtu_route "$selected_endpoint" "$peer_host" "$selected_endpoint"
[ "$pmtu_df" = 1 ]
: >"$root/wire-map/failed";browser_pmtu_route "$selected_endpoint" "$peer_host" "$selected_endpoint"
: >"$root/events";browser_pmtu_tick
[ "$(tail -1 "$root/events")" = 'pmtu-off 5' ]
wire_id=9;wire_bytes=1237;browser_pmtu_wire
[ "$pmtu_to" = "$root/dtls-remote" ]
printf 'PASS: %s TURN route profiles, exact wrapper budgets, negotiated DF gates and conservative fallback\n' "$profiles"
