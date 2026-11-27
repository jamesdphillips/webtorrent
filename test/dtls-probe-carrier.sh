. "$(dirname "$0")/dtls-fixture.sh"
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/rtc/browser-wire.sh"
mkdir "$work/wire-map";ln -s metadata "$work/dtls-info"
case ${DTLS_PROBE_BITS-256} in
    128) DTLS_RECORD_CIPHER=ECDHE-ECDSA-AES128-GCM-SHA256;DTLS_RECORD_SUITE=49195 ;;
    256) DTLS_RECORD_CIPHER=ECDHE-ECDSA-AES256-GCM-SHA384;DTLS_RECORD_SUITE=49196 ;;
    *) exit 2 ;;
esac
proxy=
carrier_clean(){
    if [ -n "$proxy" ];then kill "$proxy" 2>/dev/null || :;wait "$proxy" 2>/dev/null || :;fi
    clean
}
trap carrier_clean 0
udp_binary=$work/datagram
script/build-datagram "$udp_binary"
mkfifo "$work/server.in" "$work/client.in"
exec 6<>"$work/client.in" 9<>"$work/server.in"
relay_port=$((port+1));dtls_port=$((port+2))
"$dtls_openssl" s_server -dtls1_2 -accept "$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -cipher "$DTLS_RECORD_CIPHER" -Verify 1 -verify_return_error -CAfile "$work/client.pem" \
    -quiet <"$work/server.in" >"$work/server.out" 2>"$work/server.err" 6>&- 9>&- & server=$!
(
    exec 6>&- 9>&-
    root=$work
    trap udp_close 0
    trap 'exit 143' INT HUP TERM
    udp_open "$work/relay" "$relay_port"
    "$udp_binary" resolve 127.0.0.1 "$port" >"$work/server.addr"
    "$udp_binary" resolve 127.0.0.1 "$dtls_port" >"$work/client.addr"
    : >"$work/proxy.ready"
    while [ ! -f "$work/proxy.stop" ];do
        udp_timeout 100
        received=0;udp_receive || received=$?
        case $received in 0) ;;2) continue;;*) exit 1;;esac
        if udp_same_peer "$udp_dir/from" "$work/client.addr";then
            browser_wire_tick
            n=$(wc -c <"$udp_dir/body")
            awk -v n="$n" 'BEGIN{for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}}' >>"$work/wire"
            cat "$udp_dir/body" >>"$work/wire"
            udp_send "$work/server.addr" "$udp_dir/body"
        elif udp_same_peer "$udp_dir/from" "$work/server.addr";then
            udp_send "$work/client.addr" "$udp_dir/body"
        else exit 1;fi
    done
) >"$work/proxy.log" 2>&1 & proxy=$!
tries=0
until [ -f "$work/proxy.ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$proxy";sleep .05;done
"$work/client" 127.0.0.1 "$relay_port" dtls_configure dtls_verify dtls_state dtls_receive probe \
    127.0.0.1 "$dtls_port" + <"$work/client.in" 3<"$work/identity.p12" 4<"$fingerprint" \
    5>"$work/metadata" 6>&- 9>&- >"$work/actual" & client=$!
wait_size(){
    tries=0
    until [ -f "$1" ] && [ "$(wc -c <"$1")" -ge "$2" ];do
        tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$client";kill -0 "$proxy";sleep .1
    done
}
wait_size "$work/actual" 4
printf '\377\377\377\377' >"$work/expected"
cmp "$work/expected" "$work/actual"
set -- $(od -An -v -tu2 "$work/metadata")
[ "$#" -eq 2 ] && [ "$1" -eq "$DTLS_RECORD_SUITE" ] && [ "$2" -eq 65277 ]
message=0
for length in 32 512 1024 4096;do
    message=$((message+1));printf '%s %s\n' "$message" "$length" >"$work/wire-map/$message"
    awk -v n="$length" 'BEGIN{for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}}' >&6
    dd if=/dev/zero bs="$length" count=1 >&6 2>/dev/null
done
wait_size "$work/server.out" 5664
dd if=/dev/zero bs=5664 count=1 >"$work/plain" 2>/dev/null
cmp "$work/plain" "$work/server.out"
printf '\377\000\015\012' >&9
wait_size "$work/actual" 12
printf '\004\000\000\000\377\000\015\012' >>"$work/expected"
cmp "$work/expected" "$work/actual"
exec 6>&-
wait "$client";client=
: >"$work/proxy.stop"
wait "$proxy";proxy=
od -An -v -tu1 "$work/wire" | LC_ALL=C awk -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/dtls/wire.awk" -f test/dtls-probe-records.awk
[ ! -f "$work/wire-map/failed" ]
[ "$(awk '{print $3}' "$work/wire-map/state")" -eq 4 ]
printf 'PASS: native carrier, negotiated suite %s, plaintext sizes32/512/1024/4096, exact bytes\n' "$DTLS_RECORD_SUITE"
