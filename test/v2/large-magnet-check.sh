set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR="$V2_PROJECT/lib";export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d /tmp/webtorrent-v2-large-magnet.XXXXXXXX)
server=;driver=
trap 'stop_children "$server" "$driver";v2_work_close' 0
trap 'exit 143' INT HUP TERM
seed=$work/seed
mkdir "$seed" "$seed/peers"
od -An -v -tu1 ref/libtorrent/v2-tests/v2_multiple_files.torrent > "$seed/bytes"
awk -v info_file="$seed/info" -v plan_dir="$seed" -v download=yes -v version2=yes \
    -f "$LIB_DIR/core/utf8.awk" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/core/json.awk" \
    -f "$LIB_DIR/metainfo/discovery.awk" -f "$LIB_DIR/metainfo/files.awk" -f "$LIB_DIR/metainfo/v2.awk" -f "$LIB_DIR/metainfo/info.awk" \
    "$seed/bytes" > "$seed/json"
openssl dgst -sha256 -binary "$seed/info" > "$seed/full"
dd if="$seed/full" of="$seed/info-sha" bs=20 count=1 2>/dev/null
openssl rand 20 > "$seed/peer-id"
hash=$(od -An -v -tx1 "$seed/full" | tr -d ' \n')
build_datagram "$work/udp"
port=$((43000+$$%10000))
for transport in tcp utp;do
    : > "$seed/hash-log"
    if [ "$transport" = tcp ];then
        "$work/udp" listen "$port" /bin/sh "$V2_TEST_DIR/metadata-listen.sh" "$work" > "$work/server.out" 2> "$work/server.error" & server=$!
        ready=$work/listening
    else
        mkfifo "$work/app-in" "$work/app-out"
        exec 5<>"$work/app-in"
        /bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' stream "$work/stream" listen 0 "$port" "$work/udp" < "$work/app-out" > "$work/app-in" 5>&- 2> "$work/driver.error" & driver=$!
        /bin/sh "$V2_TEST_DIR/metadata-peer.sh" "$seed" < "$work/app-in" > "$work/app-out" 5>&- 2> "$work/server.error" & server=$!
        exec 5>&-
        ready=$work/stream/ready
    fi
    tries=0
    until [ -f "$ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .1;done
    if ! dash "$V2_PROJECT/bin/webtorrent" info "magnet:?xt=urn:btmh:1220$hash&x.pe=127.0.0.1:$port" --no-dht --transport "$transport" --state "$work/state-$transport" > "$work/$transport.json" 2> "$work/$transport.error";then
        cat "$work/$transport.error" "$work/server.error";exit 1
    fi
    jq -e --arg hash "$hash" '.InfoHash==$hash and .NumFiles==3 and .NumPieces==3002 and .TotalLength==3145728600' "$work/$transport.json" >/dev/null
    awk '$2!=6||($3!=0&&$3!=512)||$4!=512||$5!=9||$6!=22{exit 1} {roots[$1]++;seen[$1,$3]++} END{if(NR!=6)exit 1;for(r in roots)if(roots[r]!=2||seen[r,0]!=1||seen[r,512]!=1)exit 1}' "$seed/hash-log"
    stop_children "$server" "$driver";server=;driver=
done
printf 'PASS: TCP/uTP btmh metadata-only peer, 512-hash proofs and three published 1000/1001-node piece layers\n'
