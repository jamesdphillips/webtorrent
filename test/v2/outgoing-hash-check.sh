set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR="$V2_PROJECT/lib";export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
client_shell=${1-/bin/sh};transport=${2-tcp}
work=$(mktemp -d /tmp/webtorrent-v2-outgoing-hash.XXXXXXXX)
server=;client=;watchdog=;driver=
finish(){
    result=$?
    stop_children "$watchdog" "$driver" "$client" "$server"
    if [ "$result" -ne 0 ];then
        KEEP_WORK=yes
        [ ! -f "$work/timed-out" ]||printf 'FAIL: %s %s outgoing hash watchdog expired\n' "$client_shell" "$transport" >&2
    fi
    v2_work_close
}
trap finish 0
trap 'exit 143' INT HUP TERM
mkdir -p "$work/pieces" "$work/downloads/1"
od -An -v -tu1 "$V2_FIXTURE/source.torrent" > "$work/bytes"
awk -v info_file="$work/info" -v plan_dir="$work" -v download=yes \
    -f "$LIB_DIR/core/utf8.awk" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/core/json.awk" \
    -f "$LIB_DIR/metainfo/discovery.awk" -f "$LIB_DIR/metainfo/files.awk" -f "$LIB_DIR/metainfo/v2.awk" -f "$LIB_DIR/metainfo/info.awk" \
    "$work/bytes" > "$work/json"
openssl dgst -sha256 -binary "$work/info" > "$work/full"
dd if="$work/full" of="$work/info-sha" bs=20 count=1 2>/dev/null
openssl rand 20 > "$work/peer-id"
printf '65536\n' > "$work/piece-length"
printf '82048\n' > "$work/total"
printf '0\n' > "$work/private"
: > "$work/dht-pid";: > "$work/downloads/1/launched"
printf '0\n' > "$work/now"
build_datagram "$work/udp-pipe"
port=$((43000+$$%10000))
if [ "$transport" = tcp ];then
    "$work/udp-pipe" listen "$port" /bin/sh "$V2_TEST_DIR/outgoing-hash-listen.sh" "$work" > "$work/server.out" 2> "$work/server.error" & server=$!
    ready=$work/listening
else
    mkfifo "$work/app-in" "$work/app-out"
    exec 5<>"$work/app-in"
    /bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' stream "$work/stream" listen 0 "$port" "$work/udp-pipe" < "$work/app-out" > "$work/app-in" 5>&- 2> "$work/driver.error" & driver=$!
    /bin/sh "$V2_TEST_DIR/outgoing-hash-peer.sh" "$work" < "$work/app-in" > "$work/app-out" 5>&- 2> "$work/server.error" & server=$!
    exec 5>&-
    ready=$work/stream/ready
fi
tries=0
until [ -f "$ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
"$client_shell" -c '. "$LIB_DIR/core/children.sh";. "$LIB_DIR/peer/fetch.sh";peer_fetch_exec "$@"' worker "$work" 1 127.0.0.1 "$port" - no "$work/state" "$transport" > "$work/client.out" 2> "$work/client.error" & client=$!
(
    trap - 0
    nap=
    trap 'stop_children "$nap"' 0
    trap 'exit 143' INT HUP TERM
    sleep 30 & nap=$!;wait "$nap" || exit
    : > "$work/timed-out";kill "$client" "$server" ${driver:+"$driver"} 2>/dev/null || :
) & watchdog=$!
wait "$server" || { cat "$work/server.error" "$work/client.error";exit 1; };server=
[ -f "$work/passed" ] && [ ! -f "$work/timed-out" ]
cmp "$V2_FIXTURE/first" "$work/pieces/1"
cmp "$V2_FIXTURE/last" "$work/pieces/2"
printf 'PASS: %s %s outgoing hashes before payload, after HAVE and while idle; missing data rejects and a partial prefix survives task assignment\n' "$client_shell" "$transport"
