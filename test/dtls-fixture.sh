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
