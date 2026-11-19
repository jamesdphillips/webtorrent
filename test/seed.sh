set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-seed-test.XXXXXXXX")
children= seeder=
peer_option=--transport=${2-auto}
cleanup() {
    for child in $children "$seeder"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
tracker=$((42000+$$%10000)); port=$((tracker+1))
mkdir -p "$work/seed/bundle"
awk 'BEGIN {for(i=0;i<40000;i++) printf "%c",i%256}' > "$work/payload"
dd if="$work/payload" bs=1 count=27000 of="$work/seed/bundle/a" 2>/dev/null
dd if="$work/payload" bs=1 skip=27000 of="$work/seed/bundle/b" 2>/dev/null
{
    printf 'd5:filesld6:lengthi27000e4:pathl1:aeed6:lengthi13000e4:pathl1:beee4:name6:bundle12:piece lengthi32768e6:pieces40:'
    dd if="$work/payload" bs=32768 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=32768 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
url=http://127.0.0.1:$tracker/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$port" 'BEGIN {printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$tracker" "$work/tracker" & children=$!
sleep 1
if [ "${1-dash}" = system ]; then
    bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
else
    dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
fi
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null; do
    tries=$((tries+1)); [ "$tries" -lt 10 ] || { cat "$work/seed.error"; exit 1; }; sleep 1
done
sleep 1
if ! dash bin/webtorrent "$work/file.torrent" "$peer_option" --out "$work/download" > "$work/out" 2> "$work/error"; then
    cat "$work/error" "$work/seed.error"; exit 1
fi
cat "$work/download/bundle/a" "$work/download/bundle/b" > "$work/result"
cmp "$work/payload" "$work/result"
dash bin/webtorrent "$work/file.torrent" "$peer_option" --stdout > "$work/largest" 2> "$work/error" || { cat "$work/error" "$work/seed.error";exit 1; }
cmp "$work/seed/bundle/a" "$work/largest"
if command -v aria2c >/dev/null; then
    if ! aria2c --no-conf --enable-dht=false --enable-dht6=false --enable-peer-exchange=false \
        --seed-time=0 --seed-ratio=0 --bt-stop-timeout=15 --max-tries=1 \
        --dir="$work/independent" "$work/file.torrent" > "$work/aria.log" 2>&1; then
        cat "$work/aria.log" "$work/seed.error"; exit 1
    fi
    cat "$work/independent/bundle/a" "$work/independent/bundle/b" > "$work/result"
    cmp "$work/payload" "$work/result"
fi
kill "$seeder"; wait "$seeder" || :; seeder=
grep 'left=0' "$work/tracker.log" >/dev/null
grep 'event=stopped' "$work/tracker.log" >/dev/null
[ ! -s "$work/seed.out" ]
# Corrupt data must fail before any listener or tracker announcement.
printf X | dd of="$work/seed/bundle/a" bs=1 count=1 conv=notrunc 2>/dev/null
if dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/out" 2> "$work/error"; then exit 1; fi
grep 'failed torrent piece checks' "$work/error" >/dev/null
rm "$work/seed/bundle/a"
ln -s "$work/payload" "$work/seed/bundle/a"
if dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/out" 2> "$work/error"; then exit 1; fi
grep 'symbolic links' "$work/error" >/dev/null
printf 'PASS: verified seeding (%s), cross-file output, stopped announce, corrupt data rejected\n' "$peer_option"
