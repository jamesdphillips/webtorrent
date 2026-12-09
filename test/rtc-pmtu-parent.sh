set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$LIB_DIR/rtc/browser-pmtu.sh"
. "$LIB_DIR/native/datagram.sh"
. "$ICE_ROOT/agent-helper.sh"
work=$(mktemp -d /private/tmp/webtorrent-pmtu-parent.XXXXXXXX)
trap 'rm -rf "$work"' 0
root=$work;channel=test;udp_binary=$work/native;mkdir "$root/base1" "$root/wire-map"
printf '1 4:7f000001:1000:0\n' >"$root/bases"
transport_now(){ printf '5\n'; }
channel_event(){ printf '%s\n' "$*" >>"$root/events"; }
browser_pmtu_route 4:7f000001:1000:0 127.0.0.1
[ "$pmtu_epoch:$pmtu_min:$pmtu_base:$pmtu_max:$pmtu_overhead" = 1:508:1132:2048:28 ]
: >"$root/channel-established"
browser_pmtu_tick
grep -qx 'pmtu-path 5 1 508 1132 2048' "$root/events"
: >"$root/restart-data-paused";browser_pmtu_tick
[ "$pmtu_epoch:$pmtu_bound" = 2:0 ]
rm "$root/restart-data-paused";browser_pmtu_tick
grep -qx 'pmtu-path 5 2 508 1132 2048' "$root/events"
build_datagram "$work/native"
"$work/native" resolve 127.0.0.1 1000 >"$root/dtls-remote"
printf '2 7 9 1200\n' >"$root/pmtu.probe"
wire_id=9;wire_bytes=1237;browser_pmtu_wire
[ "$pmtu_to" = "$root/pmtu.to" ]
grep -qx 'pmtu-wire 5 2 7 1265 1' "$root/events"
od -An -v -tu1 "$root/dtls-remote" "$root/pmtu.to" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{if(n!=56||b[29]!=b[1]+128)exit 1;for(i=2;i<=28;i++)if(b[i]!=b[i+28])exit 1}'
wire_id=10;browser_pmtu_wire
[ "$pmtu_to" = "$root/dtls-remote" ]
wire_id=9;pmtu_epoch=3;browser_pmtu_wire
[ "$pmtu_to" = "$root/dtls-remote" ]
: >"$root/wire-map/failed";browser_pmtu_wire
last=$(tail -1 "$root/events");[ "$last" = 'pmtu-off 5' ]
: >"$root/base1/optional"
browser_pmtu_route 4:7f000001:1000:0 127.0.0.1 2>/dev/null
[ "$pmtu_max" -eq 0 ]
rm "$root/base1/optional" "$root/wire-map/failed"
printf '1 6:00000000000000000000000000000001:1000:0\n' >"$root/bases"
browser_pmtu_route 6:00000000000000000000000000000001:1000:0 ::1
[ "$pmtu_min:$pmtu_base:$pmtu_max:$pmtu_overhead" = 488:1112:2048:48 ]
"$work/native" resolve ::1 1000 >"$root/dtls-remote"
printf '%s 7 9 1200\n' "$pmtu_epoch" >"$root/pmtu.probe"
wire_id=9;wire_bytes=1237;browser_pmtu_wire
last=$(tail -1 "$root/events");[ "$last" = "pmtu-wire 5 $pmtu_epoch 7 1285 1" ]
browser_pmtu_route 4:7f000001:1000:0 127.0.0.1 4:7f000001:1001:0 7
[ "$pmtu_mode:$pmtu_df:$pmtu_min:$pmtu_base:$pmtu_max" = direct-tcp:0:2048:2048:2048 ]
browser_pmtu_tick
[ "$(tail -1 "$root/events")" = 'pmtu-off 5' ]
printf 'PASS: route budget, path epochs, pause invalidation, exact probe-only DF, IPv4/IPv6 sizes, stale records and relay fallback\n'
