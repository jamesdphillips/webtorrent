set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
proto="$V2_PROJECT"
fixture="$V2_FIXTURE"
work=$(mktemp -d /tmp/webtorrent-v2-magnet.XXXXXXXX)
seeder=
trap 'stop_children "$seeder";v2_work_close' 0
trap 'exit 143' INT HUP TERM
port=$((43000+$$%10000))
hash=$(jq -r .InfoHash "$fixture/info.json")
dash "$proto/bin/webtorrent" seed "$fixture/source.torrent" --no-dht --out "$fixture/data" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do
    tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/seed.error";exit 1; }
    kill -0 "$seeder" || { cat "$work/seed.error";exit 1; };sleep .1
done
for transport in tcp utp;do
    for family in ipv4 ipv6;do
        peer=127.0.0.1:$port
        [ "$family" != ipv6 ] || peer=[::1]:$port
        uri=magnet:?xt=urn:btmh:1220$hash\&x.pe=$peer
        name=$transport-$family
        dash "$proto/bin/webtorrent" info "$uri" --no-dht --transport "$transport" --state "$work/state-$name" > "$work/info-$name.json" 2> "$work/info-$name.error" || { cat "$work/info-$name.error" "$work/seed.error";exit 1; }
        jq -e --arg hash "$hash" '.InfoHash==$hash and .NumFiles==3 and .NumPieces==3 and .TotalLength==82048' "$work/info-$name.json" >/dev/null
        dash "$proto/bin/webtorrent" "$uri" --no-dht --transport "$transport" --resume --state "$work/state-$name" --out "$work/$name" > "$work/$name.out" 2> "$work/$name.error" || { cat "$work/$name.error" "$work/seed.error";exit 1; }
        for file in a b c;do cmp "$fixture/data/root/$file" "$work/$name/root/$file";done
    done
done
case $hash in *0) bad=${hash%?}1 ;; *) bad=${hash%?}0 ;; esac
if dash -x "$proto/bin/webtorrent" info "magnet:?xt=urn:btmh:1220$bad&x.pe=127.0.0.1:$port" --no-dht --transport tcp --state "$work/bad-state" > "$work/bad.out" 2> "$work/bad.error";then exit 1;fi
[ ! -s "$work/bad.out" ]
grep -F 'cmp -s ' "$work/bad.error" | grep -F '/info-full' >/dev/null
stop_children "$seeder";seeder=
dash "$proto/bin/webtorrent" "$fixture/source.torrent" --no-dht --resume --state "$work/state-tcp-ipv4" --out "$work/offline" > "$work/offline.out" 2> "$work/offline.error"
for file in a b c;do cmp "$fixture/data/root/$file" "$work/offline/root/$file";done
printf 'PASS: IPv4/IPv6 TCP/uTP btmh metadata and payloads, full SHA-256 identity, and offline payload resume\n'
