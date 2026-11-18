# Optional independent peer check; aria2 is only a test seeder.
export WEBTORRENT_DHT=no
set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
command -v aria2c >/dev/null || { printf 'SKIP: no independent aria2 seeder installed\n'; exit 0; }
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-interop.XXXXXXXX")
children=
cleanup() {
    for child in $children; do kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
tracker=$((42000+$$%10000)); peer=$((tracker+1))
mkdir -p "$work/seed/bundle"
awk 'BEGIN {for(i=0;i<300001;i++) printf "%c",i%256}' > "$work/payload"
dd if="$work/payload" bs=1 count=27000 of="$work/seed/bundle/a" 2>/dev/null
dd if="$work/payload" bs=1 skip=27000 of="$work/seed/bundle/b" 2>/dev/null
{
    printf 'd5:filesld6:lengthi27000e4:pathl1:aeed6:lengthi273001e4:pathl1:beee4:name6:bundle12:piece lengthi262144e6:pieces40:'
    dd if="$work/payload" bs=262144 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=262144 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
url=http://127.0.0.1:$tracker/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$peer" 'BEGIN {printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$tracker" "$work/tracker" & children="$children $!"
aria2c --no-conf --enable-dht=false --enable-dht6=false --enable-peer-exchange=false \
    --seed-ratio=0 --seed-time=2 --listen-port="$peer" \
    --check-integrity=true --dir="$work/seed" "$work/file.torrent" > "$work/seed.log" 2>&1 & children="$children $!"
tries=0
until nc -z 127.0.0.1 "$peer" 2>/dev/null; do
    tries=$((tries+1)); [ "$tries" -lt 10 ] || { cat "$work/seed.log"; exit 1; }; sleep 1
done
sleep 1
if ! dash bin/webtorrent "$work/file.torrent" --out "$work/download" > "$work/out" 2> "$work/error"; then
    cat "$work/error" "$work/seed.log"; exit 1
fi
[ ! -s "$work/out" ]
cat "$work/download/bundle/a" "$work/download/bundle/b" > "$work/result"
cmp "$work/payload" "$work/result"
printf 'PASS: download from independent aria2 TCP seeder, no HTTP seeds\n'
