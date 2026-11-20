set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. lib/ice/hosts.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-ice-bind.XXXXXXXX")
udp_pid= udp_reader=
trap 'udp_close;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
for host in localhost 127.0.0.1 ::1 ff02::1 fe80::1 2001:db8::1%en0 'fe80::1%';do
    if ice_host_open "$work/rejected" "$host" 1 65535 h1;then exit 1;fi
    [ ! -d "$work/rejected" ]
done
ice_gather_plan 1 > "$work/plan"
awk '!seen[index($5,":")?6:4]++' "$work/plan" > "$work/first"
udp_binary=$work/udp
build_datagram "$udp_binary"
count=0
while read -r foundation component priority preference host interface;do
    count=$((count+1));root=$work/host$count
    ice_host_open "$root" "$host" "$component" "$preference" "$foundation"
    [ "$(wc -c < "$udp_dir/local")" -eq 28 ]
    awk -v f="$foundation" -v c="$component" -v p="$priority" '
        NF!=8||$1!="candidate:" f||$2!=c||$3!="udp"||$4!=p||$5~/%/||$6<1||$6>65535||$7!="typ"||$8!="host"{exit 1}
        END{if(NR!=1)exit 1}' "$root/candidate"
    awk -F: 'NF!=4||($1!=4&&$1!=6)||$3<1||$3>65535{exit 1} END{if(NR!=1)exit 1}' "$root/endpoint"
    # An occupied library slot must survive a rejected second open.
    if ice_host_open "$work/occupied" "$host" 1 65535 h1;then exit 1;fi
    [ ! -d "$work/occupied" ]
    awk 'BEGIN{for(i=0;i<50000;i++)printf "%c",i%256}' > "$root/want"
    for packet in 1 2;do
        udp_timeout 5000;udp_send "$udp_dir/local" "$root/want";udp_receive
        cmp "$udp_dir/body" "$root/want"
        udp_same_peer "$udp_dir/from" "$udp_dir/local"
        : > "$root/want"
    done
    udp_close
done < "$work/first"
if [ "$count" -eq 0 ];then
    printf 'SKIP: no eligible ICE host interfaces for local socket checks\n'
else
    printf 'PASS: ICE host candidates match bound sockets; binary/empty self-UDP on %s families; occupied slot and forbidden hosts rejected\n' "$count"
fi
