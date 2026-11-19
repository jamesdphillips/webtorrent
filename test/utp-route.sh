set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C;export LC_ALL
. "$LIB_DIR/utp/listener.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-route.XXXXXXXX")
trap 'rm -rf "$work"' 0
mkdir "$work/reserved"
printf owned > "$work/reserved/keep"
if (utp_pool_open "$work/reserved") 2> "$work/error";then exit 1;fi
[ ! -e "$work/reserved/slots" ]
[ "$(cat "$work/reserved/keep")" = owned ]
packet() {
    awk -v type="$1" -v id="$2" -v port="${3-6881}" -v extra="${4-0}" 'BEGIN{
        a[1]=16;a[2]=2;a[3]=int(port/256);a[4]=port%256;a[5]=127;a[8]=1
        a[29]=type*16+1;a[31]=int(id/256);a[32]=id%256;a[44]=1;a[46]=1
        for(i=1;i<=48+extra;i++)printf "%d ",a[i]+0
        print ""
    }' > "$work/bytes"
    awk -f lib/core/bytes.awk -f lib/utp/wire.awk -f lib/utp/route.awk "$work/bytes" > "$work/route"
}
packet 4 65535
read -r kind key alternate < "$work/route"
[ "$kind" -eq 4 ] && [ "${key##*-}" -eq 0 ] && [ "${alternate##*-}" -eq 1 ] || exit 1
syn=$key
packet 0 0 6881 1
read -r kind key alternate < "$work/route"
[ "$kind" -eq 0 ] && [ "$key" = "$syn" ] || exit 1
packet 4 65535 6882
read -r kind key alternate < "$work/route"
[ "$key" != "$syn" ]
packet 3 65535
read -r kind key alternate < "$work/route"
[ "$kind" -eq 3 ] && [ "$alternate" = "$syn" ] || exit 1
for args in '4 1 6881 1' '0 1 6881 0' '5 1 6881 0';do
    set -- $args
    packet "$@"
    [ ! -s "$work/route" ]
done
udp_dir=$work/socket;mkdir "$udp_dir"
utp_pool_open "$work/pool"
n=0
while [ "$n" -lt 16 ];do mkdir "$utp_pool/slots/hold-$n";n=$((n+1));done
for type in 0 4;do
    if [ "$type" -eq 0 ];then packet "$type" 400 6881 1;else packet "$type" 400;fi
    awk '{for(i=1;i<=NF;i++)printf "%c",$i}' "$work/bytes" > "$udp_dir/packet"
    utp_pool_packet
    set -- "$utp_pool"/slots/*
    [ "$#" -eq 16 ]
    for slot do case ${slot##*/} in hold-*) ;; *) exit 1 ;; esac;done
done
utp_root=$work/expired;mkdir "$utp_root"
printf '%s\n' "$$" > "$utp_root/controller"
printf '0\n' > "$utp_root/started"
transport_now() { printf '%s\n' "$clock"; }
udp_binary=unused
printf 'syn-recv 0 0 0 0 29999 1000\n' > "$utp_root/status"
clock=29999;utp_pool_tick
clock=30000
if utp_pool_tick;then exit 1;fi
printf 'connected 0 0 0 0 0 1000\n' > "$utp_root/status"
clock=119999;utp_pool_tick
clock=120000
if utp_pool_tick;then exit 1;fi
printf 'PASS: uTP route IDs, wrap, source separation, RESET alternate ID, malformed packets and 16-session admission bound\n'
