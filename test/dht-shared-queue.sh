set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C;export LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/dht/shared.sh"
root=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-shared-queue.XXXXXXXX")
trap 'rm -rf "$root"' 0
udp_dir=$root/socket;mkdir "$udp_dir"
awk 'BEGIN{for(i=1;i<=28;i++)printf "%c",(i==1?16:(i==2?2:(i==3?26:(i==4?225:(i==5?127:(i==8?1:0))))))}' > "$udp_dir/local"
udp_pid=$$
dht_shared_open "$root/shared"
shared_root=$dht_shared
printf '%s\n' "$$" > "$root/dht-pid"
cp "$udp_dir/local" "$udp_dir/packet"
printf '\000\377\012\015' >> "$udp_dir/packet"
n=0
while [ "$n" -lt 33 ];do dht_shared_in;n=$((n+1));done
set -- "$dht_shared"/in/[0-9]*
[ "$#" -eq 32 ]
[ "$dht_in" -eq 0 ]
(
    . "$LIB_DIR/dht/shared-worker.sh"
    transport_now() { printf '1000\n'; }
    udp_binary=unused
    udp_open "$root/worker" 0
    n=0
    while [ "$n" -lt 32 ];do
        udp_receive
        cmp "$udp_dir/packet" "$root/socket/packet"
        udp_send "$udp_dir/from" "$udp_dir/body"
        n=$((n+1))
    done
    udp_send "$udp_dir/from" "$udp_dir/body"
    [ "$shared_out" -eq 0 ]
    set -- "$dht_shared"/out/[0-9]*
    [ "$#" -eq 32 ]
    udp_timeout 0
    status=0;udp_receive || status=$?
    [ "$status" -eq 2 ]
    udp_close
    kill -0 "$$"
)
sent=0
udp_send() {
    cat "$1" "$2" > "$root/reply"
    cmp "$root/reply" "$root/socket/packet"
    sent=$((sent+1))
}
dht_shared_out;[ "$sent" -eq 8 ]
dht_shared_out;dht_shared_out;dht_shared_out
[ "$sent" -eq 32 ]
dht_shared_in
[ "$dht_in" -eq 1 ]
printf 'PASS: bounded shared DHT queues, binary frames, timeout, wrap, overflow drops, fair drain and socket ownership\n'
