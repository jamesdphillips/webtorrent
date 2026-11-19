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
    while [ ! -f "$1" ];do tries=$((tries+1));[ "$tries" -lt 500 ];sleep .01;done
}
step() {
    now=$(transport_now "$udp_binary")
    awk -v role="$role" -v action="$1" -v now="$now" -v dir="$udp_dir" -v saved="$udp_dir/state-next" -v congestion="${UTP_CONGESTION-no}" \
        -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/rto.awk" -f "$LIB_DIR/utp/wire.awk" \
        -f "$LIB_DIR/utp/session.awk" -f "$LIB_DIR/utp/receive.awk" -f "$LIB_DIR/utp/send.awk" -f "$LIB_DIR/utp/congestion.awk" \
        -f test/utp-loss-step.awk "$udp_dir/state" "$udp_dir/bytes"
    mv "$udp_dir/state-next" "$udp_dir/state"
}
receive() {
    udp_timeout "$1"
    status=0;udp_receive || status=$?
    [ "$status" -eq 0 ] || return "$status"
    if [ -f "$udp_dir/to" ];then udp_same_peer "$udp_dir/from" "$udp_dir/to" || return 1
    else cp "$udp_dir/from" "$udp_dir/to" || return 1;fi
    od -An -v -tu1 "$udp_dir/body" > "$udp_dir/bytes"
}
step init
: > "$udp_dir/ready"
if [ "$role" = server ];then
    while [ ! -f "$udp_dir/done" ];do
        receive 2000;step receive;udp_send "$udp_dir/to" "$udp_dir/send"
    done
    wait_for "$root/client/done"
else
    wait_for "$root/server/ready"
    port=$(od -An -v -j2 -N2 -tu1 "$root/server/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
    "$udp_binary" resolve "$host" "$port" > "$udp_dir/to"
    start=$(transport_now "$udp_binary")
    while [ ! -f "$udp_dir/done" ];do
        step poll
        [ "$((now-start))" -lt 10000 ]
        if [ -s "$udp_dir/send" ];then
            IFS= read -r seq < "$udp_dir/send-id"
            if { [ "$seq" -eq 0 ] || [ "$seq" -eq 4 ]; } && [ ! -f "$udp_dir/drop-$seq" ];then
                cp "$udp_dir/send" "$udp_dir/drop-$seq"
            else
                [ ! -f "$udp_dir/drop-$seq" ] || cp "$udp_dir/send" "$udp_dir/retry-$seq"
                udp_send "$udp_dir/to" "$udp_dir/send"
            fi
        fi
        if receive 25;then step ack;else [ "$?" -eq 2 ];fi
    done
fi
