seed_port=$((port+1));metadata_port=$((port+2));redirect_port=$((port+3))
fixture="$V2_FIXTURE"
od -An -v -tu1 "$fixture/source.torrent" | awk -f "$LIB_DIR/core/bencode.awk" -f "$V2_TEST_DIR/info-span.awk" > "$work/info"
openssl dgst -sha256 -binary "$work/info" > "$work/full"
dd if="$work/full" of="$work/info-sha" bs=20 count=1 2>/dev/null
hash=$(od -An -v -tx1 "$work/full" | tr -d ' \n')
wire_hash=$(od -An -v -tx1 "$work/info-sha" | tr -d ' \n')
build_datagram "$work/udp"
udp_binary=$work/udp
if [ "$mode" = dht ];then
    mkdir "$work/node";: > "$work/node/bootstrap"
    dht_worker "$work/node" '' "x$(openssl rand -hex 20)" "x$wire_hash" 0 > "$work/router.out" 2> "$work/router.error" & router=$!
    tries=0
    until [ -s "$work/node/port" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$router";sleep .1;done
    router_port=$(cat "$work/node/port")
    set --
else
    url=udp://127.0.0.1:$port/announce?auth=a%2Fb
    dash test/udp-tracker-server.sh "$work/udp" "$port" "$seed_port" "$work/info-sha" "$work/tracker.log" > "$work/tracker.out" 2> "$work/tracker.error" & tracker=$!
    tries=0
    until [ -f "$work/tracker.log.ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$tracker";sleep .1;done
    set -- --no-dht
fi
{
    printf d
    if [ "$mode" = udp ];then printf '8:announce%s:%s' "${#url}" "$url";fi
    printf '4:info';cat "$work/info"
    if [ "$mode" = dht ];then printf '5:nodesll9:127.0.0.1i%seel3:::1i%seee' "$router_port" "$router_port";fi
    printf '12:piece layersd32:';cat "$fixture/b-root"
    printf '64:';cat "$fixture/layer";printf ee
} > "$work/source.torrent"
dash "$proto/bin/webtorrent" seed "$work/source.torrent" "$@" --out "$fixture/data" --port "$seed_port" --state "$work/seed-state" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/seed.error";exit 1; };kill -0 "$seeder";sleep .1;done
if [ "$mode" = dht ];then
    tries=0
    until grep "127.0.0.1 $seed_port -" "$work/node/peers" >/dev/null 2>&1;do tries=$((tries+1));[ "$tries" -lt 150 ] || { cat "$work/seed.error" "$work/router.error";exit 1; };sleep .1;done
else
    dash test/webseed-server.sh "$metadata_port" "$work/source.torrent" > "$work/http.out" 2> "$work/http.error" & http=$!
    : > "$work/redirect"
    redirect=$(printf '302 Found\r\nLocation: http://127.0.0.1:%s/source.torrent' "$metadata_port")
    dash test/webseed-server.sh "$redirect_port" "$work/redirect" "$redirect" > "$work/redirect.out" 2> "$work/redirect.error" & redirect_server=$!
    sleep 1
fi
