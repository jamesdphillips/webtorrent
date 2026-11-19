# Hold a TCP peer open while its PORT hint is verified over UDP.
mkdir "$work/probe"; : > "$work/probe/bootstrap"
probe_own=x$(openssl rand -hex 20)
dht_worker "$work/probe" '' "$probe_own" "$target" 0 & probe_router=$!
tries=0
until [ -s "$work/probe/port" ]; do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
probe_port=$(cat "$work/probe/port")
mkfifo "$work/probe.in" "$work/probe.out"
exec 3<>"$work/probe.in"
if [ "${DHT_TEST_TRANSPORT-auto}" = utp ];then
    LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' utp-stream \
        "$work/probe-stream" connect 127.0.0.1 "$port" "$udp_binary" < "$work/probe.in" > "$work/probe.out" 3>&- & probe_tcp=$!
else
    nc -w 10 127.0.0.1 "$port" < "$work/probe.in" > "$work/probe.out" 3>&- & probe_tcp=$!
fi
exec 4<"$work/probe.out"
{
    printf '\023BitTorrent protocol\000\000\000\000\000\000\000\001'
    openssl dgst -sha1 -binary "$work/info"
    printf ABCDEFGHIJKLMNOPQRST
} >&3
peer_read 68 "$work/handshake"
flag=$(od -An -j27 -N1 -tu1 "$work/handshake")
[ "$((flag%2))" -eq 1 ]
# This test client's callback records the server's advertised DHT port.
dht_hint() { received_port=$1; }
peer_frame
[ "$type" -eq 9 ] && [ "$received_port" -eq "$(cat "$seed_dir/dht/port")" ]
[ "$received_port" -eq "$port" ]
peer_send 9 "$probe_port"
tries=0
until grep "^$probe_own " "$seed_dir/dht/routes" > /dev/null; do
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1
done
stop_children "$probe_tcp";probe_tcp=
exec 3>&- 4<&-
