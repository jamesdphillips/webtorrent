set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
proto="$V2_PROJECT"
fixture="$V2_FIXTURE"
work=$(mktemp -d /tmp/webtorrent-v2-hash-exchange.XXXXXXXX)
seeder=
trap 'stop_children "$seeder";v2_work_close' 0
trap 'exit 143' INT HUP TERM
port=$((43000+$$%10000))
dash "$proto/bin/webtorrent" seed "$fixture/source.torrent" --no-dht --out "$fixture/data" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do
    tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/seed.error";exit 1; }
    kill -0 "$seeder" || { cat "$work/seed.error";exit 1; };sleep .1
done
for transport in tcp utp;do
    dash "$V2_TEST_DIR/hash-client.sh" "$work/$transport" "$port" "$transport" "$fixture" > "$work/$transport.out" 2> "$work/$transport.error" || { cat "$work/$transport.error" "$work/seed.error";exit 1; }
    cat "$work/$transport.out"
done
