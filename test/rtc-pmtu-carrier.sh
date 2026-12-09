set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LC_ALL
work=$(mktemp -d /private/tmp/webtorrent-pmtu-carrier.XXXXXXXX)
trap 'rm -rf "$work"' 0
root=$work;channel=test;udp_binary=unused
mkdir "$root/base1" "$root/wire-map"
. "$LIB_DIR/native/datagram.sh"
# Only OS route metadata is replaced. The budget calculation and codecs are real.
sed 's|/sbin/route|route_fixture|g;s|/sbin/ifconfig|ifconfig_fixture|g' "$ICE_ROOT/browser-pmtu.sh" >"$work/route.sh"
. "$work/route.sh"
route_fixture(){ printf 'interface: fixture0\n'; }
ifconfig_fixture(){ printf 'fixture0: flags=1 mtu %s\n' "$route_mtu"; }
transport_now(){ printf '1234\n'; }
channel_event(){ printf '%s\n' "$*" >>"$root/events"; }
route_case(){
 route_mtu=$1;family=$2;expected=$3
 endpoint=4:7f000001:1000:0;host=127.0.0.1
 [ "$family" != 6 ]||{ endpoint=6:00000000000000000000000000000001:1000:0;host=::1; }
 printf '1 %s\n' "$endpoint" >"$root/bases"
 browser_pmtu_route "$endpoint" "$host"
 [ "$pmtu_max" -eq "$expected" ]
 [ "$((pmtu_max+37+pmtu_overhead))" -le "$route_mtu" ]
 printf '%s %s %s %s %s 0\n' "$pmtu_epoch" "$pmtu_min" "$pmtu_base" "$pmtu_max" "$pmtu_overhead" >>"$work/routes"
}
# Jumbo route, exact-fit and first aligned size above the peer's plaintext limit.
route_case 16384 4 2048
route_case 2113 4 2048
route_case 2117 4 2048
route_case 16384 6 2048
# Lower real path ceilings continue to win; no interface MTU is changed.
route_case 1500 4 1432
route_case 1280 6 1192
route_case 576 4 508
# TCP skips packet discovery but its control packets still obey the DTLS carrier.
browser_pmtu_route "$endpoint" "$host" "$endpoint" 7
[ "$pmtu_mode:$pmtu_df:$pmtu_min:$pmtu_base:$pmtu_max" = direct-tcp:0:2048:2048:2048 ]
printf '%s %s %s %s 0 1\n' "$pmtu_epoch" "$pmtu_min" "$pmtu_base" "$pmtu_max" >>"$work/routes"
awk -v pmtu_probe="$work/probe" -f lib/core/bytes.awk -f lib/sctp/packet.awk \
 -f lib/sctp/message.awk -f lib/sctp/heartbeat.awk -f lib/sctp/send-state.awk -f lib/sctp/pmtu.awk \
 -f lib/sctp/rx.awk -f lib/sctp/sack.awk -f lib/rtc/channel-heartbeat.awk \
 -f lib/rtc/channel-pmtu.awk -f test/rtc-pmtu-carrier.awk "$work/routes"
# 2048 plaintext bytes become 2085 encrypted bytes; the carrier limit is not a
# ciphertext/UDP-size limit. Wrong-size and stale records must not certify DF.
route_case 16384 4 2048
awk 'BEGIN{for(i=0;i<28;i++)printf "%c",0}' >"$root/dtls-remote"
printf '%s 7 9 2048\n' "$pmtu_epoch" >"$root/pmtu.probe"
wire_id=9;wire_bytes=2085;browser_pmtu_wire
[ "$pmtu_to" = "$root/pmtu.to" ]
grep -qx "pmtu-wire 1234 $pmtu_epoch 7 2113 1" "$root/events"
before=$(wc -l <"$root/events")
for wire_bytes in 2084 2086;do browser_pmtu_wire;[ "$pmtu_to" = "$root/dtls-remote" ];done
wire_bytes=2085;wire_id=10;browser_pmtu_wire
[ "$pmtu_to" = "$root/dtls-remote" ]
wire_id=9;pmtu_epoch=$((pmtu_epoch+1));browser_pmtu_wire
[ "$pmtu_to" = "$root/dtls-remote" ]
[ "$(wc -l <"$root/events")" -eq "$before" ]
printf 'PASS: DTLS plaintext ceiling, bounded PMTU growth, smaller routes, TCP control budget and exact DF mapping\n'
