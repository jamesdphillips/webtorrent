. "$(dirname "$0")/dtls-fixture.sh"
inside= outside= incoming= outgoing= capture=
relay_clean() {
    for pid in "$inside" "$outside" "$incoming" "$outgoing" "$capture"; do
        [ -n "$pid" ] || continue
        kill "$pid" 2>/dev/null || :
    done
    for pid in "$inside" "$outside" "$incoming" "$outgoing" "$capture"; do
        [ -n "$pid" ] || continue
        wait "$pid" 2>/dev/null || :
    done
    clean
}
trap relay_clean 0
local_port=$((port + 1))
relay_port=$((port + 2))
dtls_port=$((port + 3))
mkfifo "$work/server.in" "$work/client.in" "$work/inside.in" "$work/outside.in"
mkfifo "$work/from-peer" "$work/from-dtls" "$work/wire.forward"
exec 6<>"$work/client.in" 7<>"$work/inside.in" 8<>"$work/outside.in" 9<>"$work/server.in"
"$dtls_openssl" s_server -dtls1_2 -accept "$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -cipher "$DTLS_RECORD_CIPHER" -Verify 1 -verify_return_error -CAfile "$work/client.pem" \
    -quiet <"$work/server.in" >"$work/server.out" 2>"$work/server.err" \
    6>&- 7>&- 8>&- 9>&- & server=$!
# Each plain UDP pipe has one fixed peer. FIFO frames retain datagram boundaries.
dash script/route-udp in "$work/outside.in" "$work/send.lock" "$work/inside.in" \
    local:remote VOkJxbRl1RmTxUk/WvJxBt 127.0.0.1 "$port" <"$work/from-peer" \
    6>&- 7>&- 8>&- 9>&- & incoming=$!
tee "$work/wire" <"$work/from-dtls" >"$work/wire.forward" 6>&- 7>&- 8>&- 9>&- & capture=$!
dash script/route-udp out "$work/outside.in" "$work/send.lock" <"$work/wire.forward" \
    6>&- 7>&- 8>&- 9>&- & outgoing=$!
"$work/client" 127.0.0.1 "$port" - dtls_verify dtls_state dtls_receive - \
    127.0.0.1 "$local_port" <"$work/outside.in" >"$work/from-peer" \
    6>&- 7>&- 8>&- 9>&- & outside=$!
"$work/client" 127.0.0.1 "$dtls_port" - dtls_verify dtls_state dtls_receive - \
    127.0.0.1 "$relay_port" <"$work/inside.in" >"$work/from-dtls" \
    6>&- 7>&- 8>&- 9>&- & inside=$!
sleep 1
"$work/client" 127.0.0.1 "$relay_port" dtls_configure dtls_verify dtls_state dtls_receive probe \
    127.0.0.1 "$dtls_port" <"$work/client.in" 3<"$work/identity.p12" 4<"$fingerprint" \
    >"$work/actual" 6>&- 7>&- 8>&- 9>&- & client=$!
wait_size() {
    tries=0
    until [ "$(wc -c < "$1")" -ge "$2" ]; do
        tries=$((tries + 1))
        [ "$tries" -lt 10 ] && kill -0 "$client" 2>/dev/null || { cat "$work/server.err" >&2; exit 1; }
        sleep 1
    done
}
for length in 32 512 1024 4096;do
    awk -v n="$length" 'BEGIN{for(i=0;i<4;i++){printf "%c",n%256;n=int(n/256)}}' >&6
    dd if=/dev/zero bs="$length" count=1 >&6 2>/dev/null
done
wait_size "$work/server.out" 5664
dd if=/dev/zero bs=5664 count=1 >"$work/expected" 2>/dev/null
cmp "$work/expected" "$work/server.out"
printf '\377\000\015\012' >&9
wait_size "$work/actual" 8
printf '\004\000\000\000\377\000\015\012' >"$work/expected"
cmp "$work/expected" "$work/actual"
exec 6>&-
wait "$client"; client=
grep webtorrent-client "$work/server.err" >/dev/null
printf 'PASS: mutual DTLS and binary datagrams through the shared-port router\n'
