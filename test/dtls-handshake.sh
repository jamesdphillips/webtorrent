# OpenSSL is an existing test peer only, not a transport runtime dependency.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dtls.XXXXXXXX")
server= client=
clean() {
    if [ -n "$client" ]; then kill "$client" 2>/dev/null || :; wait "$client" 2>/dev/null || :; fi
    if [ -n "$server" ]; then kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; fi
    if [ "${KEEP_WORK:-no}" = yes ]; then printf 'Test files: %s\n' "$work" >&2
    else rm -rf "$work"
    fi
}
trap clean 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
sdk=$(xcrun --show-sdk-path)
for framework in Security Network CoreFoundation; do
    ln -s "$sdk/System/Library/Frameworks/$framework.framework/$framework.tbd" "$work/lib$framework.tbd"
done
../shcc-cli/bin/cc -native lib/os-block.c src/dtls-verify.c src/dtls-client.c \
    -L "$work" -lSecurity -lNetwork -lCoreFoundation -lffi -o "$work/client"
openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=localhost -days 1 \
    -keyout "$work/key.pem" -out "$work/cert.pem" >"$work/cert.log" 2>&1
openssl pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" \
    -passout pass:probe -out "$work/identity.p12"
fingerprint=$work/fingerprint
openssl x509 -in "$work/cert.pem" -outform DER | openssl dgst -sha256 -binary >"$fingerprint"
port=$((40000 + $$ % 10000))
# Feed a response after the handshake; Connection data remains DTLS-encrypted.
printf pong >"$work/pong"
printf ping >"$work/ping"
mkfifo "$work/server.in"
exec 9<>"$work/server.in"
openssl s_server -dtls1_2 -accept "127.0.0.1:$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -Verify 1 -verify_return_error -CAfile "$work/cert.pem" \
    -quiet -naccept 1 <"$work/server.in" >"$work/server.out" 2>"$work/server.err" & server=$!
sleep 1
"$work/client" 127.0.0.1 "$port" ping "$fingerprint" \
    dtls_configure dtls_verify dtls_state dtls_receive probe 3<"$work/identity.p12" >"$work/actual" & client=$!
tries=0
until [ "$(wc -c < "$work/server.out")" -ge 4 ]; do
    tries=$((tries + 1))
    [ "$tries" -lt 8 ] && kill -0 "$client" 2>/dev/null || { cat "$work/server.err" >&2; exit 1; }
    sleep 1
done
cmp "$work/ping" "$work/server.out"
printf pong >&9
wait "$client"
client=
cmp "$work/pong" "$work/actual"
grep 'verify return:1' "$work/server.err" >/dev/null
status=0
"$work/client" 127.0.0.1 "$port" ping "$fingerprint" \
    dtls_configure dtls_verify dtls_state dtls_receive wrong-password \
    3<"$work/identity.p12" >"$work/bad-identity" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/bad-identity" ]
status=0
"$work/client" 127.0.0.1 "$port" ping "$fingerprint" \
    dtls_configure dtls_verify dtls_state dtls_receive probe \
    3</dev/null >"$work/no-identity" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/no-identity" ]
kill "$server" 2>/dev/null || :
wait "$server" 2>/dev/null || :
server=
openssl s_server -dtls1_2 -accept "127.0.0.1:$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -quiet -naccept 1 <"$work/pong" >"$work/reject.out" 2>"$work/reject.err" & server=$!
sleep 1
wrong=$work/wrong
dd if=/dev/zero of="$wrong" bs=32 count=1 2>/dev/null
status=0
"$work/client" 127.0.0.1 "$port" ping "$wrong" \
    dtls_configure dtls_verify dtls_state dtls_receive probe 3<"$work/identity.p12" >"$work/rejected" || status=$?
[ "$status" -eq 3 ] && [ ! -s "$work/rejected" ]
malformed=$work/malformed-fingerprint
dd if=/dev/zero of="$malformed" bs=31 count=1 2>/dev/null
status=0
"$work/client" 127.0.0.1 "$port" ping "$malformed" \
    dtls_configure dtls_verify dtls_state dtls_receive probe 3<"$work/identity.p12" >"$work/malformed" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/malformed" ]
otool -L "$work/client" >"$work/libraries"
cat "$work/libraries"
awk 'NR > 1 {
    if ($1 !~ /^\/usr\/lib\// && $1 !~ /^\/System\/Library\//) exit 1
    count++
} END { if (count != 5) exit 1 }' "$work/libraries"
printf 'Transport binary bytes: %s\n' "$(wc -c < "$work/client" | tr -d ' ')"
printf 'PASS: mutual OS DTLS, payload, rejected bad identities/fingerprints\n'
