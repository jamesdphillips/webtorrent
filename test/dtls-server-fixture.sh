set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/native/build-transport.sh"
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/frame.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-dtls-server.XXXXXXXX")
native=;client=;timer=
clean(){
    stop_children "$native" "$client" "$timer";exec 5<&- 8>&- 9>&-
    if [ "${KEEP_WORK-no}" = yes ];then printf 'DTLS server files: %s\n' "$work" >&2
    else rm -rf "$work";fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
dtls_openssl=${DTLS_OPENSSL-/usr/bin/openssl}
build_transport "$work/pipe"
for role in server client;do
    "$dtls_openssl" ecparam -name prime256v1 -genkey -noout -out "$work/$role.key"
    "$dtls_openssl" req -new -x509 -key "$work/$role.key" -days 1 -subj "/CN=webtorrent-$role" \
        -out "$work/$role.pem" >"$work/$role-cert.log" 2>&1
done
"$dtls_openssl" pkcs12 -export -inkey "$work/server.key" -in "$work/server.pem" \
    -passout pass:probe -out "$work/identity.p12"
"$dtls_openssl" x509 -in "$work/client.pem" -outform DER |
    "$dtls_openssl" dgst -sha256 -binary >"$work/client.pin"
printf '\377\377\377\377' >"$work/notice"
printf 'A\000\377Z' >"$work/from-server"
printf '\377\012\000\015' >"$work/from-client"
listen_port() {
    tries=0
    while :;do
        /usr/sbin/lsof -nP -a -p "$native" -iUDP -Fn >"$dir/socket" 2>/dev/null || :
        port=$(awk -v host="$host" '
            /^n/{name=substr($0,2);expected=(host=="::1"?"[::1]:":"127.0.0.1:")
                if(index(name,expected)!=1)exit 1
                sub(/^.*:/,"",name);if(name!~/^[0-9]+$/||name<1||name>65535)exit 1
                found=name
            }END{if(found)print found}' "$dir/socket") || return 1
        [ -z "$port" ] || return 0
        kill -0 "$native" 2>/dev/null || return 1
        tries=$((tries+1));[ "$tries" -lt 80 ] || return 1;sleep .05
    done
}
wait_client_bytes() {
    tries=0
    until [ -s "$dir/client.out" ] && [ "$(wc -c <"$dir/client.out")" -ge 4 ];do
        kill -0 "$native";kill -0 "$client"
        tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05
    done
}
