set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
command -v aria2c >/dev/null || { printf 'SKIP: no independent aria2 peer installed\n'; exit 0; }
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-magnet-interop.XXXXXXXX")
ours= theirs= tracker=
cleanup() {
    for child in "$ours" "$theirs" "$tracker"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000+$$%10000)); other=$((port+1)); announce=$((port+2))
mkdir "$work/seed"
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny7:padding20000:'
    awk 'BEGIN {for(i=0;i<20000;i++) printf "%c",i%256}'
    printf '12:piece lengthi16384e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf e
} > "$work/info"
hash=$(openssl dgst -sha1 "$work/info"); hash=${hash##* }
url=http://127.0.0.1:$announce/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$port" 'BEGIN {printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$announce" "$work/tracker" & tracker=$!
dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/ours.out" 2> "$work/ours.error" & ours=$!
sleep 2
uri="magnet:?xt=urn:btih:$hash&tr=http%3A%2F%2F127.0.0.1%3A$announce%2Fannounce"
if ! aria2c --no-conf --enable-dht=false --enable-dht6=false --enable-peer-exchange=false \
    --seed-time=0 --seed-ratio=0 --bt-stop-timeout=15 --max-tries=1 \
    --dir="$work/download" "$uri" > "$work/aria.log" 2>&1; then cat "$work/aria.log" "$work/ours.error"; exit 1; fi
cmp "$work/seed/tiny" "$work/download/tiny"
aria2c --no-conf --enable-dht=false --enable-dht6=false --enable-peer-exchange=false \
    --seed-time=2 --seed-ratio=0 --listen-port="$other" \
    --check-integrity=true --dir="$work/seed" "$work/file.torrent" > "$work/aria-seed.log" 2>&1 & theirs=$!
sleep 2
if ! dash bin/webtorrent "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$other" --stdout > "$work/out" 2> "$work/error"; then
    cat "$work/error" "$work/aria-seed.log"; exit 1
fi
cmp "$work/seed/tiny" "$work/out"
printf 'PASS: magnet metadata and payload interoperate with aria2 in both directions\n'
