set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-magnet-reject.XXXXXXXX")
server=
cleanup() {
    [ -z "$server" ] || { kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; }
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000+$$%10000))
for mode in wrong-hash wrong-part oversized; do
    rm -f "$work/sent"
    dash test/metadata-server.sh "$port" "$mode" "$work/sent" & server=$!
    sleep 1
    if dash bin/webtorrent info "magnet:?xt=urn:btih:0123456789012345678901234567890123456789&x.pe=127.0.0.1:$port" > "$work/out" 2> "$work/error"; then exit 1; fi
    [ ! -s "$work/out" ] && [ -s "$work/error" ]
    [ -f "$work/sent" ] || { cat "$work/error"; exit 1; }
    kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; server=
    port=$((port+1))
done
printf 'PASS: rejected corrupt, wrong-part, and oversized magnet metadata\n'
