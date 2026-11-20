set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
proto="$V2_PROJECT"
LIB_DIR=$proto/lib;export LIB_DIR
WEBTORRENT_DHT=yes;export WEBTORRENT_DHT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/dht/token.sh"
. "$LIB_DIR/dht/worker.sh"
mode=${1-dht}
work=$(mktemp -d /tmp/webtorrent-v2-discovery.XXXXXXXX)
seeder=;router=;tracker=;http=;redirect_server=
trap 'stop_children "$seeder" "$router" "$tracker" "$http" "$redirect_server";v2_work_close' 0
trap 'exit 143' INT HUP TERM
port=$((43000+$$%9000))
. "$V2_TEST_DIR/discovery-fixture.sh"
for family in ipv4 ipv6;do
    transport=tcp;[ "$family" != ipv6 ] || transport=utp
    uri=magnet:?xt=urn:btmh:1220$hash
    if [ "$mode" = dht ];then
        node=127.0.0.1:$router_port;[ "$family" != ipv6 ] || node=[::1]:$router_port
        set -- --dht-node "$node"
    else
        tracker_url=udp%3A%2F%2F127.0.0.1%3A$port
        [ "$family" != ipv6 ] || tracker_url=udp%3A%2F%2F%5B%3A%3A1%5D%3A$port
        uri=$uri\&tr=$tracker_url%2Fannounce%3Fauth%3Da%252Fb
        set -- --no-dht
    fi
    dash "$proto/bin/webtorrent" info "$uri" "$@" --transport "$transport" --state "$work/state-$family" > "$work/info-$family.json" 2> "$work/info-$family.error" || { cat "$work/info-$family.error";exit 1; }
    jq -e --arg hash "$hash" '.InfoHash==$hash and .NumPieces==3 and .TotalLength==82048' "$work/info-$family.json" >/dev/null
    dash "$proto/bin/webtorrent" "$uri" "$@" --transport "$transport" --state "$work/state-$family" --out "$work/$family" > "$work/$family.out" 2> "$work/$family.error" || { cat "$work/$family.error" "$work/seed.error";exit 1; }
    for file in a b c;do cmp "$fixture/data/root/$file" "$work/$family/root/$file";done
    if [ "$mode" = dht ];then [ -s "$work/state-$family/dht-routes" ];fi
done
source=$work/source.torrent
if [ "$mode" = udp ];then source=http://127.0.0.1:$redirect_port/source.torrent;fi
dash "$proto/bin/webtorrent" "$source" "$@" --transport utp --state "$work/local-state" --out "$work/local" > "$work/local.out" 2> "$work/local.error" || { cat "$work/local.error";exit 1; }
for file in a b c;do cmp "$fixture/data/root/$file" "$work/local/root/$file";done
if [ "$mode" = udp ];then
    awk '$1=="announce"{families[$8]=1} END{if(!families[2]||!families[30])exit 1}' "$work/tracker.log"
    [ -s "$work/source.torrent.log" ] && [ -s "$work/redirect.log" ]
fi
printf 'PASS: v2 %s discovery uses truncated wire identity with full magnet identity; IPv4/TCP, IPv6/uTP, exact payloads and torrent source discovery\n' "$mode"
