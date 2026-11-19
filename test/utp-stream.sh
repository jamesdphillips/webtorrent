set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
. ./test/utp-stream-app.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-stream.XXXXXXXX")
server=;client=;watcher=;relay=;app=
close_stream() {
    stream_result=$?
    stop_children "$watcher" "$client" "$server" "$relay" "$app"
    if [ "$stream_result" -ne 0 ];then
        for file in "$work"/*/client/status "$work"/*/server/status;do
            if [ -f "$file" ];then printf '%s: ' "$file" >&2;cat "$file" >&2;fi
        done
    fi
    if [ "$stream_result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'Kept %s\n' "$work" >&2;fi
}
trap close_stream 0
trap 'exit 143' INT HUP TERM
stream_deadline() {
    timer=
    trap 'stop_children "$timer"' 0
    trap 'exit 143' INT HUP TERM
    sleep 180 & timer=$!
    wait "$timer"
    kill "$client" "$server" 2>/dev/null || :
}
build_datagram "$work/udp"
LC_ALL=C;export LC_ALL
awk 'BEGIN{for(i=0;i<16385;i++)printf "%c",(i*37)%256}' > "$work/client-in"
awk 'BEGIN{for(i=0;i<21001;i++)printf "%c",(i*11+7)%256}' > "$work/server-in"
for family in 4 6;do
    root=$work/$family;mkdir "$root"
    if [ "$family" -eq 4 ];then host=127.0.0.1;else host=::1;fi
    input=$work/server-in;output=$root/server-out
    if [ "${UTP_HALF-no}" = yes ];then
        mkfifo "$root/app-in" "$root/app-out"
        input=$root/app-in;output=$root/app-out
        stream_application > "$root/app.log" 2>&1 & app=$!
    fi
    dash test/utp-stream-peer.sh "$root/server" listen "$host" 0 "$work/udp" \
        < "$input" > "$output" 2> "$root/server.log" & server=$!
    tries=0
    while [ ! -f "$root/server/ready" ];do
        tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$server";sleep .01
    done
    port=$(od -An -v -j2 -N2 -tu1 "$root/server/socket/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
    if [ "${UTP_RELAY-no}" = yes ];then
        dash test/utp-stream-relay.sh "$root" "$host" "$port" "$work/udp" > "$root/relay.log" 2>&1 & relay=$!
        tries=0
        while [ ! -f "$root/relay/ready" ];do
            tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$relay";sleep .01
        done
        port=$(od -An -v -j2 -N2 -tu1 "$root/relay/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
    fi
    dash test/utp-stream-peer.sh "$root/client" connect "$host" "$port" "$work/udp" \
        < "$work/client-in" > "$root/client-out" 2> "$root/client.log" & client=$!
    stream_deadline & watcher=$!
    if ! wait "$client";then cat "$root/client.log" "$root/server.log" >&2;exit 1;fi
    client=
    if ! wait "$server";then cat "$root/client.log" "$root/server.log" >&2;exit 1;fi
    server=
    if [ -n "$app" ];then wait "$app";app=;fi
    stop_children "$watcher";watcher=
    if [ -n "$relay" ];then
        : > "$root/stop-relay";wait "$relay";relay=
        if [ "${UTP_ZERO-no}" = yes ];then
        [ -s "$root/relay/probe-delay" ]
        else
        for side in client server;do
            for mark in control retried fin fin-ack;do [ -f "$root/relay/$side-$mark" ];done
        done
        awk '$1<3{exit 1}' "$root/relay/client-fin-count" "$root/relay/server-fin-count"
        fi
    fi
    cmp "$work/server-in" "$root/client-out"
    cmp "$work/client-in" "$root/server-out"
    [ -f "$root/server/output-done" ] && [ -f "$root/client/output-done" ]
    for side in client server;do
        set -- "$root/$side"/payload-*
        [ ! -e "$1" ]
        awk '$1=="s" && $2=="phase"{phase=$3}$1=="t" && $2=="count"{count=$3}$1=="r" && $2=="eof"{eof=$3}
            END{if(phase=="syn-sent" || count!=0 || eof!=1)exit 1}' "$root/$side/state"
    done
done
printf 'PASS: uTP IPv4/IPv6 duplex byte streams, real handshake, retained delivery, FINs, and EOF\n'
