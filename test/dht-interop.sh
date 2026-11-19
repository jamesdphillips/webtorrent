set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C; export LC_ALL
aria2=$(command -v aria2c) || { printf 'SKIP: aria2c is not installed\n'; exit 0; }
LIB_DIR=$PWD/lib
. ./test/dht-helper.sh
. ./lib/native/datagram.sh
. ./lib/core/clock.sh
. ./lib/dht/token.sh
. ./lib/dht/worker.sh
udp_binary=$work/udp
aria= worker=
cleanup() {
    for child in "$worker" "$aria"; do
        [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 1' 1 2 15
bin/webtorrent-build-datagram "$udp_binary"
port=$(awk -v seed="$$" 'BEGIN{srand(seed);print 30000+int(rand()*30000)}')
"$aria2" --no-conf --console-log-level=warn --summary-interval=0 --dir="$work" --dht-file-path="$work/dht" \
    --enable-dht=true --enable-dht6=false --disable-ipv6=true --dht-listen-port="$port" --listen-port="$port" \
    --dht-entry-point="127.0.0.1:$port" --bt-enable-lpd=false --enable-peer-exchange=false --bt-save-metadata=false \
    --bt-metadata-only=true "magnet:?xt=urn:btih:${target#x}" > "$work/aria.log" 2>&1 & aria=$!
sleep 1
kill -0 "$aria" || { cat "$work/aria.log"; exit 1; }
"$udp_binary" resolve 127.0.0.1 "$port" > "$work/bootstrap-address"
printf -- '- x%s\n' "$(od -An -v -tx1 "$work/bootstrap-address" | tr -d ' \n')" > "$node/bootstrap"
dht_worker "$node" '' "x$(openssl rand -hex 20)" "$target" 0 & worker=$!
start=$(transport_now "$udp_binary"); now=$start
verified=no
while [ "$((now-start))" -lt 15000 ]; do
    if [ -f "$node/state" ] && awk '$1=="C" && $4>0 && $7==1 && $9!="-"{found=1}END{exit !found}' "$node/state"; then verified=yes; break; fi
    kill -0 "$worker" 2>/dev/null || exit 1
    sleep .1
    now=$(transport_now "$udp_binary")
done
[ "$verified" = yes ] || { cat "$work/aria.log"; exit 1; }
printf 'PASS: independent aria2 DHT worker bootstrap, verified routing, get_peers token\n'
