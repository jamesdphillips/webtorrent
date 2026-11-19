set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-tracker-test.XXXXXXXX")
trap 'rm -rf "$work"' 0
parse() {
    od -An -v -tu1 "$work/input" > "$work/bytes"
    awk -f lib/core/utf8.awk -f lib/core/bencode.awk -f lib/core/json.awk \
        -f lib/tracker/response.awk "$work/bytes" > "$work/result" 2> "$work/error"
}
printf 'd8:intervali60e5:peers6:\177\000\000\001\032\341e' > "$work/input"
parse
[ "$(cat "$work/result")" = '127.0.0.1 6881 -' ]
printf 'd8:intervali60e5:peersld2:ip9:localhost7:peer id20:abcdefghijklmnopqrst4:porti6881eeee' > "$work/input"
parse
[ "$(cat "$work/result")" = 'localhost 6881 6162636465666768696a6b6c6d6e6f7071727374' ]
printf 'd8:intervali60e5:peersld2:ip3:::14:porti6881eeee' > "$work/input"
parse
[ "$(cat "$work/result")" = '::1 6881 -' ]
for encoded in \
    'd14:failure reason4:nopee' \
    'd8:intervali60e5:peers1:xe' \
    'd8:intervali0e5:peers0:e' \
    'd8:intervali60e5:peersld2:ip2:-x4:porti80eeee' \
    'd8:intervali60e5:peersld2:ip9:localhost4:porti65536eeee'; do
    printf '%s' "$encoded" > "$work/input"
    if parse; then exit 1; fi
    [ -s "$work/error" ]
done
printf 'PASS: compact and original tracker peers, IDs, failures, invalid endpoints\n'
