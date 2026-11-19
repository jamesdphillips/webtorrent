set -eu
root=$1;role=$2;host=$3;udp_binary=$4
if [ "${UTP_TRACE-no}" = yes ];then PS4="+$role: ";set -x;fi
LIB_DIR=$PWD/lib
LC_ALL=C;export LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
trap udp_close 0
trap 'exit 143' INT HUP TERM
udp_open "$root/$role" 0
: > "$udp_dir/state";: > "$udp_dir/bytes"
: > "$udp_dir/ready"
wait_for() {
    tries=0
    while [ ! -f "$1" ];do tries=$((tries+1));[ "$tries" -lt 300 ];sleep .01;done
}
step() {
    now=$(transport_now "$udp_binary")
    awk -v role="$role" -v action="$1" -v now="$((now*1000))" \
        -v saved="$udp_dir/state-next" -v sink="$udp_dir/received" \
        -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/utp/wire.awk" -f "$LIB_DIR/utp/session.awk" \
        -f test/utp-socket-step.awk "$udp_dir/state" "$udp_dir/bytes" > "$udp_dir/send"
    mv "$udp_dir/state-next" "$udp_dir/state"
}
receive() {
    udp_timeout 2000;udp_receive
    od -An -v -tu1 "$udp_dir/body" > "$udp_dir/bytes"
}
bound_receive() {
    while :;do
        receive
        if udp_same_peer "$udp_dir/from" "$udp_dir/to";then return;fi
        : > "$udp_dir/ignored"
    done
}
target_server() {
    wait_for "$root/server/ready"
    port=$(od -An -v -j2 -N2 -tu1 "$root/server/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
    "$udp_binary" resolve "$host" "$port" > "$udp_dir/to"
}
case $role in
    server)
        receive;cp "$udp_dir/from" "$udp_dir/to";cp "$udp_dir/body" "$udp_dir/syn"
        step accept
        # Deliberately discard the first STATE response.
        : > "$udp_dir/accepted"
        bound_receive;step repeat;udp_send "$udp_dir/to" "$udp_dir/send"
        bound_receive;step receive;udp_send "$udp_dir/to" "$udp_dir/send"
        step data;udp_send "$udp_dir/to" "$udp_dir/send"
        bound_receive;step ack
        [ -f "$udp_dir/ignored" ] ;;
    client)
        target_server;wait_for "$root/stranger/ready"
        step start;udp_send "$udp_dir/to" "$udp_dir/send"
        udp_timeout 100;status=0;udp_receive || status=$?
        [ "$status" -eq 2 ]
        wait_for "$root/stranger/sent"
        step retry;udp_send "$udp_dir/to" "$udp_dir/send"
        bound_receive;step connect
        step data;udp_send "$udp_dir/to" "$udp_dir/send"
        bound_receive;step ack
        bound_receive;step receive;udp_send "$udp_dir/to" "$udp_dir/send" ;;
    stranger)
        target_server;wait_for "$root/server/accepted"
        udp_send "$udp_dir/to" "$root/server/syn"
        wait_for "$root/server/ignored";: > "$udp_dir/sent" ;;
esac
