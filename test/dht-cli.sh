set -eu
export WEBTORRENT_DHT=yes
transport=--transport=${DHT_TEST_TRANSPORT-auto}
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LIB_DIR=$PWD/lib
. ./test/dht-helper.sh
. ./lib/native/datagram.sh
. ./lib/core/clock.sh
. ./lib/dht/token.sh
. ./lib/dht/worker.sh
. ./lib/peer/wire.sh
router= seeder= probe_router= probe_tcp= held_dht=
cleanup() {
    [ -z "$held_dht" ] || kill -CONT "$held_dht" 2>/dev/null || :
    stop_children "${read_child-}" "$probe_tcp" "$probe_router" "$seeder" "$router"
    exec 3>&- 4<&-
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM
mkdir "$work/seed" "$work/temp"
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf e
} > "$work/info"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
target=x$hash
udp_binary=$work/udp
bin/webtorrent-build-datagram "$udp_binary"
dht_worker "$node" '' "x$(openssl rand -hex 20)" "$target" 0 & router=$!
tries=0
until [ -s "$node/port" ]; do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
router_port=$(cat "$node/port")
{ printf d4:info;cat "$work/info";printf '5:nodesll9:127.0.0.1i%seel3:::1i%seeee' "$router_port" "$router_port"; } > "$work/file.torrent"
port=$((54000+$$%8000))
TMPDIR=$work/temp;export TMPDIR
bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" --state "$work/seed-state" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep "127.0.0.1 $port -" "$node/peers" > /dev/null 2>&1; do
    tries=$((tries+1));[ "$tries" -lt 150 ] || { cat "$work/seed.error";exit 1; };sleep .1
done
uri=magnet:?xt=urn:btih:$hash
bin/webtorrent info "$uri" "$transport" --dht-node "127.0.0.1:$router_port" --state "$work/client-state" > "$work/json" 2> "$work/error" || { cat "$work/error";exit 1; }
jq -e --arg h "$hash" '.InfoHash==$h and .Name=="tiny"' "$work/json" > /dev/null
[ -s "$work/client-state/dht-routes" ]
dash bin/webtorrent "$uri" "$transport" --dht-node "127.0.0.1:$router_port" --state "$work/client-state" --out "$work/download" > "$work/out" 2> "$work/error" || { cat "$work/error";exit 1; }
cmp "$work/seed/tiny" "$work/download/tiny"
bin/webtorrent "$work/file.torrent" "$transport" --out "$work/local" --state "$work/local-state" > "$work/out" 2> "$work/error" || { cat "$work/error";exit 1; }
cmp "$work/seed/tiny" "$work/local/tiny"
bin/webtorrent info "$uri" "$transport" --dht-node "[::1]:$router_port" --state "$work/v6-state" > "$work/json" 2> "$work/error" || { cat "$work/error";exit 1; }
jq -e --arg h "$hash" '.InfoHash==$h' "$work/json" > /dev/null
if bin/webtorrent info "$uri" --no-dht --dht-node "127.0.0.1:$router_port" --state "$work/disabled-state" > "$work/out" 2> "$work/error"; then exit 1; fi
[ ! -e "$work/disabled-state" ] && [ ! -s "$work/out" ]
# A private torrent must not use a supplied DHT bootstrap.
{
    printf 'd4:infod6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf '7:privatei1ee5:nodesll9:127.0.0.1i%seeee' "$router_port"
} > "$work/private.torrent"
if bin/webtorrent "$work/private.torrent" --stdout --dht-node "127.0.0.1:$router_port" --state "$work/private-state" > "$work/out" 2> "$work/error"; then exit 1; fi
[ ! -e "$work/private-state" ] && [ ! -s "$work/out" ]
set -- $(find "$work/temp" -name native-pid)
[ "$#" -eq 1 ]
native=$(cat "$1")
seed_dir=${1%/dht/native-pid}
. ./test/dht-port-client.sh
[ "${DHT_TEST_TRANSPORT-auto}" != utp ] || . ./test/dht-stall-client.sh
kill "$seeder";wait "$seeder" || :;seeder=
if kill -0 "$native" 2>/dev/null; then exit 1; fi
[ -s "$work/seed-state/dht-routes" ]
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
printf 'PASS: CLI DHT IPv4/IPv6, nodes, magnets, cache, metadata, payload, PORT probes, private exclusion, shutdown\n'
