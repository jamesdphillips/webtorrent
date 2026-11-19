set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-udp-tracker-test.XXXXXXXX")
tracker= seeder=
mode=${1-good}
cleanup() {
    for child in "$tracker" "$seeder"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000+$$%10000)); peer_port=$((port+1))
mkdir "$work/seed"
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf e
} > "$work/info"
openssl dgst -sha1 -binary "$work/info" > "$work/hash"
url="UDP://127.0.0.1:$port/announce?auth=a%2Fb"
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file.torrent"
bin/webtorrent-build-datagram "$work/datagram"
dash test/udp-tracker-server.sh "$work/datagram" "$port" "$peer_port" "$work/hash" "$work/tracker.log" "$mode" & tracker=$!
sleep 1
if [ "$mode" = quiet ]; then
    bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$peer_port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
else
    dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$peer_port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
fi
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null; do
    tries=$((tries+1)); [ "$tries" -lt 10 ] || { cat "$work/seed.error"; exit 1; }; sleep 1
done
. lib/core/clock.sh
started=$(transport_now "$work/datagram")
if [ "$mode" = quiet ]; then
    tries=0
    until grep connect "$work/tracker.log" >/dev/null 2>&1; do
        tries=$((tries+1)); [ "$tries" -lt 10 ] || exit 1; sleep 1
    done
    started=$(transport_now "$work/datagram")
    kill "$seeder"; wait "$seeder" || :; seeder=
    finished=$(transport_now "$work/datagram")
    [ "$((finished-started))" -lt 7000 ]
    printf 'PASS: pending UDP tracker request stops promptly under the system shell\n'
    exit 0
fi
if ! dash bin/webtorrent "$work/file.torrent" --out "$work/download" > "$work/out" 2> "$work/error"; then
    cat "$work/error" "$work/seed.error" "$work/tracker.log";exit 1
fi
if [ "$mode" = drop ]; then
    finished=$(transport_now "$work/datagram")
    [ "$((finished-started))" -ge 14000 ]
fi
cmp "$work/seed/tiny" "$work/download/tiny"
[ ! -s "$work/out" ]
grep "announce 2 $peer_port 0" "$work/tracker.log" >/dev/null
url="udp://[::1]:$port/announce?auth=a%2Fb"
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file6.torrent"
dash bin/webtorrent "$work/file6.torrent" --stdout > "$work/out" 2> "$work/error" || { cat "$work/error"; exit 1; }
cmp "$work/seed/tiny" "$work/out"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
uri="magnet:?xt=urn:btih:$hash&tr=udp%3A%2F%2F127.0.0.1%3A$port%2Fannounce%3Fauth%3Da%252Fb&tr=udp%3A%2F%2F%5B%3A%3A1%5D%3A$port%2Fannounce%3Fauth%3Da%252Fb"
dash bin/webtorrent "$uri" --stdout > "$work/out" 2> "$work/error" || { cat "$work/error"; exit 1; }
cmp "$work/seed/tiny" "$work/out"
awk '$1=="announce" && $3==6881 && $4==1 {keys[$6]=1;families[$8]=1;n++}
END{for(k in keys)count++;if(n<2 || count!=1 || !families[2] || !families[30])exit 1}' "$work/tracker.log"
kill "$seeder";wait "$seeder" || :;seeder=
grep "announce 3 $peer_port 0" "$work/tracker.log" >/dev/null
printf 'PASS: UDP tracker discovery, verified download, magnet lookup, seed start/stop, URL data\n'
