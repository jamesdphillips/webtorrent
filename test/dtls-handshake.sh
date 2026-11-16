# OpenSSL is an existing test peer only, not a transport runtime dependency.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dtls.XXXXXXXX")
server=
clean() {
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
fingerprint=$(openssl x509 -in "$work/cert.pem" -outform DER | openssl dgst -sha256 | sed 's/.*= //')
port=$((40000 + $$ % 10000))
# Feed a response after the handshake; Connection data remains DTLS-encrypted.
printf pong >"$work/pong"
openssl s_server -dtls1_2 -accept "127.0.0.1:$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -quiet -naccept 1 <"$work/pong" >"$work/server.out" 2>"$work/server.err" & server=$!
sleep 1
"$work/client" 127.0.0.1 "$port" ping "$fingerprint" \
    dtls_configure dtls_verify dtls_state dtls_receive >"$work/actual"
cmp "$work/pong" "$work/actual"
kill "$server" 2>/dev/null || :
wait "$server" 2>/dev/null || :
server=
openssl s_server -dtls1_2 -accept "127.0.0.1:$port" -cert "$work/cert.pem" \
    -key "$work/key.pem" -quiet -naccept 1 <"$work/pong" >"$work/reject.out" 2>"$work/reject.err" & server=$!
sleep 1
wrong=0000000000000000000000000000000000000000000000000000000000000000
status=0
"$work/client" 127.0.0.1 "$port" ping "$wrong" \
    dtls_configure dtls_verify dtls_state dtls_receive >"$work/rejected" || status=$?
[ "$status" -eq 3 ] && [ ! -s "$work/rejected" ]
malformed=111111111111111111111111111111111111111111111111111111111111111g
status=0
"$work/client" 127.0.0.1 "$port" ping "$malformed" \
    dtls_configure dtls_verify dtls_state dtls_receive >"$work/malformed" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/malformed" ]
otool -L "$work/client" >"$work/libraries"
cat "$work/libraries"
awk 'NR > 1 {
    if ($1 !~ /^\/usr\/lib\// && $1 !~ /^\/System\/Library\//) exit 1
    count++
} END { if (count != 5) exit 1 }' "$work/libraries"
printf 'Transport binary bytes: %s\n' "$(wc -c < "$work/client" | tr -d ' ')"
printf 'PASS: OS DTLS handshake, payload, rejected wrong/malformed fingerprints\n'
