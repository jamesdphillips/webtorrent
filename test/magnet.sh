set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-magnet.XXXXXXXX")
seeder= tracker=
cleanup() {
    for child in "$seeder" "$tracker"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000+$$%10000)); announce_port=$((port+1))
mkdir "$work/parser"
# Fixed vector: ASCII foobar followed by fourteen zero bytes.
printf 'magnet:?xt=urn:btih:MZXW6YTBOIAAAAAAAAAAAAAAAAAAAAAA\n' |
    awk -v directory="$work/parser" -f lib/metainfo/magnet.awk
vector=$(od -An -v -tx1 "$work/parser/info-sha" | tr -d ' \n')
[ "$vector" = 666f6f6261720000000000000000000000000000 ]
mkdir "$work/seed" "$work/temp"
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny7:padding20000:'
    awk 'BEGIN {for(i=0;i<20000;i++) printf "%c",i%256}'
    printf '12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf e
} > "$work/info"
{ printf d4:info; cat "$work/info"; printf e; } > "$work/file.torrent"
hash=$(openssl dgst -sha1 "$work/info"); hash=${hash##* }
base32=$(openssl dgst -sha1 -binary "$work/info" | od -An -v -tu1 | awk '
    {for(i=1;i<=NF;i++) {n=n*256+$i;bits+=8;while(bits>=5) {bits-=5;c=int(n/(2^bits));n%=2^bits;printf "%s",substr("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567",c+1,1)}}}')
dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null; do
    tries=$((tries+1)); [ "$tries" -lt 10 ] || { cat "$work/seed.error"; exit 1; }; sleep 1
done
TMPDIR=$work/temp
export TMPDIR
uri="MAGNET:?xt=urn:btih:$hash&x.pe=127.0.0.1%3A$port"
dash bin/webtorrent info "$uri" > "$work/out" 2> "$work/error" || { cat "$work/error"; exit 1; }
jq -e --arg hash "$hash" '.Name=="tiny" and .InfoHash==$hash' "$work/out" >/dev/null
dash bin/webtorrent "magnet:?xt=urn:btih:$base32&x.pe=127.0.0.1:$port" --stdout > "$work/out" 2> "$work/error" || { cat "$work/error"; exit 1; }
cmp "$work/seed/tiny" "$work/out"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$port" 'BEGIN {printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$announce_port" "$work/tracker" & tracker=$!
sleep 1
uri="magnet:?xt=urn:btih:$hash&tr=http%3A%2F%2F127.0.0.1%3A$announce_port%2Fannounce"
dash bin/webtorrent "$uri" --out "$work/download" > "$work/out" 2> "$work/error" || { cat "$work/error"; exit 1; }
cmp "$work/seed/tiny" "$work/download/tiny"
for uri in 'magnet:?dn=missing' 'magnet:?xt=urn:btih:nope' \
    "magnet:?xt=urn:btih:$hash&x.pe=--bad:9" "magnet:?xt=urn:btih:$hash&tr=%0a" \
    "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1%00:$port"; do
    if dash bin/webtorrent info "$uri" > "$work/out" 2> "$work/error"; then exit 1; fi
    [ ! -s "$work/out" ]
done
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
printf 'PASS: magnets, hex/base32, direct and tracker discovery, multi-block binary metadata\n'
