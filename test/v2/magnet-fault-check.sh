set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR="$V2_PROJECT/lib";export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d /tmp/webtorrent-v2-magnet-fault.XXXXXXXX)
servers=
trap 'stop_children $servers;v2_work_close' 0
trap 'exit 143' INT HUP TERM
seed=$work/seed
mkdir "$seed" "$seed/peers"
od -An -v -tu1 "$V2_FIXTURE/source.torrent" > "$seed/bytes"
awk -v info_file="$seed/info" -v plan_dir="$seed" -v download=yes -v version2=yes \
    -f "$LIB_DIR/core/utf8.awk" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/core/json.awk" \
    -f "$LIB_DIR/metainfo/discovery.awk" -f "$LIB_DIR/metainfo/files.awk" -f "$LIB_DIR/metainfo/v2.awk" -f "$LIB_DIR/metainfo/info.awk" \
    "$seed/bytes" > "$seed/json"
openssl dgst -sha256 -binary "$seed/info" > "$seed/full"
dd if="$seed/full" of="$seed/info-sha" bs=20 count=1 2>/dev/null
openssl rand 20 > "$seed/peer-id"
hash=$(od -An -v -tx1 "$seed/full" | tr -d ' \n')
build_datagram "$work/udp"
port=$((43000+$$%9000));base_port=$port
start_peer(){
    directory=$1;fault=$2;listen_port=$3
    mkdir "$directory"
    ln -s "$work/udp" "$directory/udp"
    ln -s "$seed" "$directory/seed"
    V2_HASH_FAULT=$fault "$work/udp" listen "$listen_port" /bin/sh "$V2_TEST_DIR/metadata-listen.sh" "$directory" > "$directory/out" 2> "$directory/error" &
    server=$!;servers="$servers $server"
    tries=0
    until [ -f "$directory/listening" ];do
        tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .1
    done
}
for fault in corrupt short fields reject;do
    start_peer "$work/$fault" "$fault" "$port"
    if dash "$V2_PROJECT/bin/webtorrent" info "magnet:?xt=urn:btmh:1220$hash&x.pe=127.0.0.1:$port" --no-dht --transport tcp --state "$work/state-$fault" > "$work/$fault.json" 2> "$work/$fault.error";then exit 1;fi
    [ ! -s "$work/$fault.json" ]
    stop_children "$server";servers=
    port=$((port+1))
done
start_peer "$work/bad-first" corrupt "$port"
bad_port=$port;port=$((port+1))
start_peer "$work/good-second" '' "$port"
dash "$V2_PROJECT/bin/webtorrent" info "magnet:?xt=urn:btmh:1220$hash&x.pe=127.0.0.1:$bad_port&x.pe=127.0.0.1:$port" --no-dht --transport tcp --state "$work/state-good" > "$work/good.json" 2> "$work/good.error"
jq -e --arg hash "$hash" '.InfoHash==$hash and .NumPieces==3' "$work/good.json" >/dev/null
printf 'PASS: btmh rejects corrupt, short, mismatched and rejected hash replies; a later honest peer still resolves\n'
