# OpenSSL is an existing test peer only, not a transport runtime dependency.
set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dtls.XXXXXXXX")
dtls_openssl=${DTLS_OPENSSL:-/usr/bin/openssl}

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
bin/webtorrent-build-transport "$work/client"
for role in server client; do
    "$dtls_openssl" ecparam -name prime256v1 -genkey -noout -out "$work/$role.key"
    "$dtls_openssl" req -new -x509 -key "$work/$role.key" -subj "/CN=webtorrent-$role" \
        -days 1 -out "$work/$role.pem" >"$work/$role-cert.log" 2>&1
done
cp "$work/server.key" "$work/key.pem"
cp "$work/server.pem" "$work/cert.pem"
"$dtls_openssl" pkcs12 -export -inkey "$work/client.key" -in "$work/client.pem" \
    -passout pass:probe -out "$work/identity.p12"
fingerprint=$work/fingerprint
"$dtls_openssl" x509 -in "$work/cert.pem" -outform DER | "$dtls_openssl" dgst -sha256 -binary >"$fingerprint"
port=$((40000 + $$ % 10000))
