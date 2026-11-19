set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-datagram-time.XXXXXXXX")
udp_reader=;udp_pid=
trap 'udp_close;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
udp_binary=$work/udp
udp_open "$work/socket" 0
[ "$udp_received" -eq 0 ]
port=$(od -An -v -j2 -N2 -tu1 "$udp_dir/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
printf sample > "$work/want"
for host in 127.0.0.1 ::1;do
    "$udp_binary" resolve "$host" "$port" > "$work/to"
    before=$(transport_now "$udp_binary")
    udp_timeout 2000
    udp_send "$work/to" "$work/want"
    udp_read 4 "$udp_dir/size"
    seen=$(transport_now "$udp_binary")
    sleep .3
    udp_size=$(od -An -v -tu1 "$udp_dir/size" | awk '{for(i=1;i<=NF;i++){n+=$i*p;p*=256}}BEGIN{p=1}END{print n}')
    udp_read "$udp_size" "$udp_dir/packet"
    dd if="$udp_dir/packet" bs=1 count=28 2>/dev/null > "$work/raw-address"
    udp_packet
    after=$(transport_now "$udp_binary")
    awk -v before="$before" -v seen="$seen" -v after="$after" -v stamp="$udp_received" 'BEGIN{
        lower=(before*1000)%4294967296
        elapsed=(stamp-lower+4294967296)%4294967296
        lag=(after*1000-stamp+4294967296)%4294967296
        if(elapsed>(seen-before+1)*1000 || lag<200000)exit 1
    }'
    cmp "$udp_dir/body" "$work/want"
    cmp "$udp_dir/from" "$work/to"
    cat "$udp_dir/from" "$udp_dir/body" > "$work/canonical"
    cmp "$udp_dir/packet" "$work/canonical"
    udp_send "$work/raw-address" "$work/want"
    udp_receive
    cmp "$udp_dir/body" "$work/want"
    cmp "$udp_dir/from" "$work/to"
done
printf 'PASS: IPv4/IPv6 socket arrival timestamps precede application delay; raw replies and normalized endpoints\n'
