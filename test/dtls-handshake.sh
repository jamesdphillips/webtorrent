. "$(dirname "$0")/dtls-fixture.sh"
# Feed a response after the handshake; Connection data remains DTLS-encrypted.
printf pong >"$work/pong"
printf ping >"$work/ping"
mkfifo "$work/server.in"
exec 9<>"$work/server.in"
"$dtls_openssl" s_server -dtls1_2 -accept "$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -Verify 1 -verify_return_error -CAfile "$work/client.pem" \
    -quiet <"$work/server.in" >"$work/server.out" 2>"$work/server.err" & server=$!
sleep 1
mkfifo "$work/client.in"
exec 8<>"$work/client.in"
"$work/client" 127.0.0.1 "$port" dtls_configure dtls_verify dtls_state dtls_receive probe \
    <"$work/client.in" 3<"$work/identity.p12" 4<"$fingerprint" 5>"$work/metadata" 8>&- 9>&- >"$work/actual" & client=$!
wait_size() {
    tries=0
    until [ "$(wc -c < "$1")" -ge "$2" ]; do
        tries=$((tries + 1))
        [ "$tries" -lt 8 ] && kill -0 "$client" 2>/dev/null || { cat "$work/server.err" >&2; exit 1; }
        sleep 1
    done
}
printf '\004\000\000\000ping' >&8
wait_size "$work/server.out" 4
cmp "$work/ping" "$work/server.out"
printf pong >&9
wait_size "$work/actual" 8
printf '\004\000\000\000pong' >"$work/expected"
cmp "$work/expected" "$work/actual"
printf '\004\000\000\000\000\377\012\015' >&8
wait_size "$work/server.out" 8
printf '\000\377\012\015' >>"$work/ping"
cmp "$work/ping" "$work/server.out"
printf '\000\377\001\002' >&9
wait_size "$work/actual" 16
printf '\004\000\000\000\000\377\001\002' >>"$work/expected"
cmp "$work/expected" "$work/actual"
exec 8>&-
wait "$client"
client=
[ ! -s "$work/metadata" ]
grep 'verify return:1' "$work/server.err" >/dev/null
grep webtorrent-client "$work/server.err" >/dev/null
status=0
"$work/client" 127.0.0.1 "$port" \
    dtls_configure dtls_verify dtls_state dtls_receive wrong-password \
    3<"$work/identity.p12" 4<"$fingerprint" >"$work/bad-identity" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/bad-identity" ]
status=0
"$work/client" 127.0.0.1 "$port" \
    dtls_configure dtls_verify dtls_state dtls_receive probe \
    3</dev/null 4<"$fingerprint" >"$work/no-identity" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/no-identity" ]
kill "$server" 2>/dev/null || :
wait "$server" 2>/dev/null || :
server=
"$dtls_openssl" s_server -dtls1_2 -accept "$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -quiet <"$work/pong" >"$work/reject.out" 2>"$work/reject.err" & server=$!
sleep 1
wrong=$work/wrong
dd if=/dev/zero of="$wrong" bs=32 count=1 2>/dev/null
status=0
"$work/client" 127.0.0.1 "$port" \
    dtls_configure dtls_verify dtls_state dtls_receive probe 3<"$work/identity.p12" 4<"$wrong" >"$work/rejected" || status=$?
[ "$status" -eq 3 ] && [ ! -s "$work/rejected" ]
malformed=$work/malformed-fingerprint
dd if=/dev/zero of="$malformed" bs=31 count=1 2>/dev/null
status=0
"$work/client" 127.0.0.1 "$port" \
    dtls_configure dtls_verify dtls_state dtls_receive probe 3<"$work/identity.p12" 4<"$malformed" >"$work/malformed" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/malformed" ]
otool -L "$work/client" >"$work/libraries"
cat "$work/libraries"
awk 'NR > 1 {
    if ($1 !~ /^\/usr\/lib\// && $1 !~ /^\/System\/Library\//) exit 1
    count++
} END { if (count != 4) exit 1 }' "$work/libraries"
printf 'Transport binary bytes: %s\n' "$(wc -c < "$work/client" | tr -d ' ')"
printf 'PASS: mutual OS DTLS, payload, rejected bad identities/fingerprints\n'
