set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
proto="$V2_PROJECT"
fixture="$V2_FIXTURE"
work=$(mktemp -d /tmp/webtorrent-v2-transfer.XXXXXXXX)
mkdir "$work/temp"
tracker=;seeder=
trap 'stop_children "$seeder" "$tracker";v2_work_close' 0
trap 'exit 143' INT HUP TERM
tracker_port=$((43000+$$%10000));seed_port=$((tracker_port+1))
url=http://127.0.0.1:$tracker_port/announce
{
    printf 'd8:announce%s:%s' "${#url}" "$url"
    dd if="$fixture/source.torrent" bs=1 skip=1 2>/dev/null
} > "$work/source.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$seed_port" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$tracker_port" "$work/tracker" > "$work/tracker.out" 2> "$work/tracker.error" & tracker=$!
sleep 1
TMPDIR=$work/temp dash "$proto/bin/webtorrent" seed "$work/source.torrent" --no-dht --out "$fixture/data" --port "$seed_port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do
    tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/seed.error";exit 1; }
    kill -0 "$seeder" || { cat "$work/seed.error";exit 1; };sleep .1
done
for transport in tcp utp;do
    if ! dash "$proto/bin/webtorrent" "$work/source.torrent" --no-dht --transport "$transport" --resume --state "$work/state-$transport" --out "$work/$transport" > "$work/$transport.out" 2> "$work/$transport.error";then
        cat "$work/$transport.error" "$work/seed.error";exit 1
    fi
    grep -F 'contacting peer' "$work/$transport.error" >/dev/null
    for file in a b c;do cmp "$fixture/data/root/$file" "$work/$transport/root/$file";done
done
set -- "$work/temp"/webtorrent-info.*/payload
[ "$#" -eq 1 ] && [ -f "$1" ]
printf X | dd of="$1" bs=1 count=1 conv=notrunc 2>/dev/null
if dash "$proto/bin/webtorrent" "$work/source.torrent" --no-dht --transport tcp --resume --state "$work/bad-state" --out "$work/bad-peer" > "$work/bad-peer.out" 2> "$work/bad-peer.error";then exit 1;fi
[ ! -e "$work/bad-peer/root" ]
[ -z "$(find "$work/bad-state/pieces" -name '*.5' -type f)" ]
printf a | dd of="$1" bs=1 count=1 conv=notrunc 2>/dev/null
stop_children "$seeder";seeder=
dash "$proto/bin/webtorrent" "$work/source.torrent" --no-dht --resume --state "$work/state-tcp" --out "$work/offline" > "$work/offline.out" 2> "$work/offline.error"
for file in a b c;do cmp "$fixture/data/root/$file" "$work/offline/root/$file";done
if grep -F 'contacting peer' "$work/offline.error" >/dev/null;then exit 1;fi
bad=$(find "$work/state-tcp/pieces" -name '*.5' -type f)
[ -n "$bad" ]
printf X | dd of="$bad" bs=1 count=1 conv=notrunc 2>/dev/null
if dash "$proto/bin/webtorrent" "$work/source.torrent" --no-dht --transport tcp --resume --state "$work/state-tcp" --out "$work/corrupt" > "$work/corrupt.out" 2> "$work/corrupt.error";then exit 1;fi
[ ! -e "$work/corrupt/root" ]
[ -z "$(find "$work/state-tcp/pieces" -name '.resume.*' -type f)" ]
printf 'PASS: v2 transfers, rooted paths, file-aligned short pieces, TCP/uTP and offline verified resume\n'
