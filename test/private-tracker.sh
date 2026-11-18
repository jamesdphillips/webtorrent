set -eu
export WEBTORRENT_DHT=yes
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. ./lib/core/children.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-private.XXXXXXXX")
seeder= announcer= empty_server= good_server= bad_server=
trap 'stop_children "$announcer" "$seeder" "$empty_server" "$good_server" "$bad_server";rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir "$work/seed" "$work/temp"
TMPDIR=$work/temp;export TMPDIR
port=$((26000+$$%9000))
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf '7:privatei1ee'
} > "$work/info"
{ printf d4:info;cat "$work/info";printf e; } > "$work/seed.torrent"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
bin/webtorrent seed "$work/seed.torrent" --out "$work/seed" --port "$port" --state "$work/state" --dht-node 127.0.0.1:9 > "$work/out" 2> "$work/seed.error" & seeder=$!
printf 'd8:intervali60e5:peers0:e' > "$work/empty"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$port" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/good"
printf failure > "$work/bad"
dash test/webseed-server.sh "$((port+1))" "$work/empty" & empty_server=$!
dash test/webseed-server.sh "$((port+2))" "$work/good" & good_server=$!
dash test/webseed-server.sh "$((port+3))" "$work/bad" '503 Unavailable' & bad_server=$!
sleep 1
torrent() {
    printf 'd13:announce-listl'
    for url do printf 'l%s:%se' "${#url}" "$url";done
    printf e4:info;cat "$work/info";printf e
}
empty=http://127.0.0.1:$((port+1))/announce
good=http://127.0.0.1:$((port+2))/announce
bad=http://127.0.0.1:$((port+3))/announce
torrent "$empty" "$good" > "$work/healthy.torrent"
if bin/webtorrent "$work/healthy.torrent" --out "$work/blocked" --state "$work/state" --dht-node 127.0.0.1:9 > "$work/out" 2> "$work/error"; then exit 1;fi
[ ! -s "$work/good.log" ] && [ ! -s "$work/out" ]
torrent "$bad" "$good" "$empty" > "$work/fallback.torrent"
bin/webtorrent "$work/fallback.torrent" --out "$work/download" --state "$work/state" --dht-node 127.0.0.1:9 > "$work/out" 2> "$work/error" || { cat "$work/error";exit 1; }
cmp "$work/seed/tiny" "$work/download/tiny"
uri="magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$port"
if bin/webtorrent "$uri" --stdout --state "$work/state" > "$work/out" 2> "$work/error"; then exit 1;fi
[ ! -s "$work/out" ] && [ ! -e "$work/state" ]
second=$((port+4))
bin/webtorrent seed "$work/fallback.torrent" --out "$work/seed" --port "$second" --state "$work/state" > "$work/out" 2> "$work/error" & announcer=$!
tries=0
while :; do
    selected=no
    for file in "$work/temp"/*/private-tracker; do [ ! -s "$file" ] || selected=yes;done
    [ "$selected" = no ] || break
    tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1
done
kill "$announcer";wait "$announcer" || :;announcer=
grep "port=$second.*event=stopped" "$work/good.log" > /dev/null
if grep "port=$second" "$work/empty.log" "$work/bad.log" | grep stopped > /dev/null; then exit 1;fi
[ "$(wc -l < "$work/empty.log")" -eq 1 ]
[ ! -e "$work/state" ]
printf 'PASS: private tracker selection, failed-tracker fallback, stopped selection, no direct hints or DHT\n'
