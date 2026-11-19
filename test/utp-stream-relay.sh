set -eu
root=$1;host=$2;port=$3;udp_binary=$4
LIB_DIR=$PWD/lib
LC_ALL=C;export LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
trap udp_close 0
trap 'exit 143' INT HUP TERM
udp_open "$root/relay" 0
"$udp_binary" resolve "$host" "$port" > "$udp_dir/server"
payload() {
    od -An -v -tu1 "$udp_dir/body" | awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/utp/wire.awk" -f test/utp-stream-payload.awk
}
acks_fin() {
    od -An -v -tu1 "$udp_dir/body" | awk -v ack_only=1 -v final="$final" \
        -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/utp/wire.awk" -f test/utp-stream-payload.awk
}
: > "$udp_dir/ready"
while [ ! -f "$root/stop-relay" ];do
    udp_timeout 100
    status=0;udp_receive || status=$?
    if [ "$status" -eq 2 ];then continue;fi
    [ "$status" -eq 0 ]
    set -- $(od -An -v -N20 -tu1 "$udp_dir/body" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{
        if(n!=20)exit 1;print int(b[1]/16),b[17]*256+b[18],b[19]*256+b[20]}')
    [ "$#" -eq 3 ]
    kind=$1;seq=$2;ack=$3
    if udp_same_peer "$udp_dir/from" "$udp_dir/server";then
        [ -f "$udp_dir/client" ] || continue
        side=server;other=client
    else
        if [ ! -f "$udp_dir/client" ];then
            [ "$kind" -eq 4 ] || continue
            cp "$udp_dir/from" "$udp_dir/client"
        fi
        udp_same_peer "$udp_dir/from" "$udp_dir/client" || continue
        side=client;other=server
    fi
    if [ "${UTP_ZERO-no}" = yes ];then
        if [ "$kind" -eq 2 ] && [ "$side" = server ] && [ ! -f "$udp_dir/zero-state" ];then
            transport_now "$udp_binary" > "$udp_dir/zero-at"
            od -An -v -tu1 "$udp_dir/body" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{
                for(i=13;i<=16;i++)b[i]=0;for(i=1;i<=n;i++)printf "%c",b[i]}' > "$udp_dir/zero-packet"
            udp_send "$udp_dir/client" "$udp_dir/zero-packet"
            : > "$udp_dir/zero-state";continue
        fi
        if [ "$kind" -eq 0 ] && [ "$side" = client ] && [ ! -f "$udp_dir/probe-delay" ];then
            IFS= read -r started < "$udp_dir/zero-at"
            current=$(transport_now "$udp_binary")
            [ "$((current-started))" -ge 15000 ]
            printf '%s\n' "$((current-started))" > "$udp_dir/probe-delay"
        fi
        udp_send "$udp_dir/$other" "$udp_dir/body";continue
    fi
    if { [ "$kind" -eq 4 ] && [ "$side" = client ]; } || { [ "$kind" -eq 2 ] && [ "$side" = server ]; };then
        if [ ! -f "$udp_dir/$side-control" ];then : > "$udp_dir/$side-control";continue;fi
    fi
    if [ "$kind" -eq 0 ];then
        if [ ! -f "$udp_dir/$side-data" ];then
            printf '%s\n' "$seq" > "$udp_dir/$side-data"
            payload > "$udp_dir/$side-payload"
            continue
        fi
        IFS= read -r first < "$udp_dir/$side-data"
        if [ "$seq" -eq "$first" ];then
            payload > "$udp_dir/retry"
            cmp "$udp_dir/retry" "$udp_dir/$side-payload"
            : > "$udp_dir/$side-retried"
        fi
    fi
    if [ "$kind" -eq 1 ];then
        if [ ! -f "$udp_dir/$side-fin" ];then
            printf '%s\n' "$seq" > "$udp_dir/$side-fin"
            printf '1\n' > "$udp_dir/$side-fin-count";continue
        fi
        IFS= read -r count < "$udp_dir/$side-fin-count"
        printf '%s\n' "$((count+1))" > "$udp_dir/$side-fin-count"
    fi
    if [ "$kind" -le 2 ] && [ -f "$udp_dir/$other-fin" ];then
        IFS= read -r final < "$udp_dir/$other-fin"
        IFS= read -r count < "$udp_dir/$other-fin-count"
        if [ "$count" -lt 3 ] && [ "$(acks_fin)" -eq 1 ];then : > "$udp_dir/$side-fin-ack";continue;fi
    fi
    udp_send "$udp_dir/$other" "$udp_dir/body"
done
