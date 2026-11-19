set -eu
root=$1;role=$2;host=$3;udp_binary=$4
LIB_DIR=$PWD/lib
LC_ALL=C;export LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
trap udp_close 0
trap 'exit 143' INT HUP TERM
udp_open "$root/$role" 0
: > "$udp_dir/state";: > "$udp_dir/bytes"
wait_for() {
    tries=0
    while [ ! -f "$1" ];do tries=$((tries+1));[ "$tries" -lt 300 ];sleep .01;done
}
step() {
    now=$(transport_now "$udp_binary")
    awk -v role="$role" -v action="$1" -v now="$((now*1000))" -v dir="$udp_dir" \
        -v saved="$udp_dir/state-next" -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/utp/wire.awk" \
        -f "$LIB_DIR/utp/session.awk" -f "$LIB_DIR/utp/receive.awk" \
        -f test/utp-reorder-step.awk "$udp_dir/state" "$udp_dir/bytes"
    mv "$udp_dir/state-next" "$udp_dir/state"
}
receive() {
    udp_timeout 2000;udp_receive
    if [ -f "$udp_dir/to" ];then udp_same_peer "$udp_dir/from" "$udp_dir/to"
    else cp "$udp_dir/from" "$udp_dir/to";fi
    od -An -v -tu1 "$udp_dir/body" > "$udp_dir/bytes"
}
step init
: > "$udp_dir/ready"
if [ "$role" = server ];then
    for action in gap duplicate fin-gap fill;do
        receive;step "$action";udp_send "$udp_dir/to" "$udp_dir/send"
    done
    wait_for "$root/client/filled"
    step drain;udp_send "$udp_dir/to" "$udp_dir/send"
else
    wait_for "$root/server/ready"
    port=$(od -An -v -j2 -N2 -tu1 "$root/server/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
    "$udp_binary" resolve "$host" "$port" > "$udp_dir/to"
    for entry in one:gap duplicate:duplicate fin:fin-gap zero:fill;do
        udp_send "$udp_dir/to" "$udp_dir/${entry%%:*}"
        receive;step "${entry#*:}"
    done
    : > "$udp_dir/filled"
    receive;step open
fi
