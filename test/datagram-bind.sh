set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. lib/native/datagram.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-bind.XXXXXXXX")
udp_pid= udp_reader= server=
trap 'stop_children "$server";udp_close;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
udp_binary=$work/udp
build_datagram "$udp_binary"
for host in 127.0.0.1 ::1;do
    root=$work/$host;mkdir "$root"
    "$udp_binary" resolve "$host" 0 > "$root/address"
    (
        trap udp_close 0
        udp_open "$root/bound" 0 "$root/address"
        cp "$udp_dir/local" "$root/local";touch "$root/ready"
        for message in 1 2;do
            udp_timeout 5000;udp_receive
            udp_send "$udp_dir/from" "$udp_dir/body"
        done
        tries=0
        until [ -f "$root/done" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05;done
    ) & server=$!
    tries=0
    until [ -f "$root/ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .05;done
    od -An -v -tu1 "$root/local" | awk '
        {for(i=1;i<=NF;i++)b[++n]=$i}
        END{if(n!=28||!(b[3]*256+b[4]))exit 1;b[3]=b[4]=0;for(i=1;i<=28;i++)printf "%c",b[i]}
    ' > "$root/zero-port"
    cmp "$root/zero-port" "$root/address"
    # Binding the same live endpoint must fail without a success frame.
    if "$udp_binary" bind < "$root/local" > "$root/duplicate";then exit 1;fi
    [ ! -s "$root/duplicate" ]
    udp_open "$root/peer" 0
    awk 'BEGIN{for(i=0;i<50000;i++)printf "%c",i%256}' > "$root/want"
    for message in 1 2;do
        udp_timeout 5000;udp_send "$root/local" "$root/want";udp_receive
        cmp "$udp_dir/body" "$root/want"
        udp_same_peer "$udp_dir/from" "$root/local"
        : > "$root/want"
    done
    touch "$root/done";wait "$server";server=;udp_close
done
# Truncated and invalid family/length records must never publish a bound socket.
for bytes in 0 27 28;do
    dd if=/dev/zero bs=1 count="$bytes" > "$work/invalid" 2>/dev/null
    if "$udp_binary" bind < "$work/invalid" > "$work/out";then exit 1;fi
    [ ! -s "$work/out" ]
done
printf bad > "$work/invalid"
if udp_open "$work/rejected" 0 "$work/invalid";then exit 1;fi
[ ! -d "$work/rejected" ]
printf 'PASS: exact IPv4/IPv6 binds, two-way binary/empty UDP, occupied endpoints and malformed bind records\n'
