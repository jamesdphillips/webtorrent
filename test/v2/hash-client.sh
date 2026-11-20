set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib"
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/merkle/root.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
. "$LIB_DIR/merkle/proof.sh"
work=$1;port=$2;peer_transport=$3;fixture=$4
mkdir "$work"
read_child=;net=
trap 'peer_disconnect' 0
trap 'exit 143' INT HUP TERM
dht_port(){ return 1; }
host=127.0.0.1;expected_id=-;private=0;peer_poll=no
od -An -v -tu1 "$fixture/source.torrent" | awk -f "$LIB_DIR/core/bencode.awk" -f "$V2_TEST_DIR/info-span.awk" > "$work/info"
openssl dgst -sha256 -binary "$work/info" > "$work/full"
dd if="$work/full" of="$work/info-sha" bs=20 count=1 2>/dev/null
openssl rand 20 > "$work/peer-id"
peer_connect extended
root=$(od -An -v -tx1 "$fixture/b-root" | tr -d ' \n')
request() {
    base=$1;start=$2;count=$3;proof=$4;expected=$5;request_root=${6-$root}
    awk -v root="$request_root" -v base="$base" -v start="$start" -v count="$count" -v proof="$proof" \
        -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/peer/hashes.awk" -f "$V2_TEST_DIR/hash-emit.awk" > "$work/request"
    { printf '\000\000\000\061';cat "$work/request"; } >&3
    messages=0
    while :;do
        peer_frame;messages=$((messages+1));[ "$messages" -le 8 ]
        [ "$type" -ne 1 ]
        case $type in 22|23) break ;; esac
    done
    [ "$type" -eq "$expected" ]
    dd if="$work/message" of="$work/reply-fields" bs=1 skip=1 count=48 2>/dev/null
    dd if="$work/request" of="$work/request-fields" bs=1 skip=1 count=48 2>/dev/null
    cmp "$work/reply-fields" "$work/request-fields"
    if [ "$type" -eq 22 ];then
        dd if="$work/message" of="$work/hashes" bs=1 skip=49 2>/dev/null
        v2_proof "$base" "$start" "$count" "$proof" 3 "$root" < "$work/hashes"
    else [ "$length" -eq 49 ];fi
}
request 2 0 2 0 22
request 0 0 2 2 22
request 0 4 2 2 22
request 0 6 2 2 22
request 1 0 2 1 23
request 0 1 2 2 23
request 0 8 2 2 23
request 0 0 2 3 23
request 0 0 1024 2 23
request 0 0 2 2 23 0000000000000000000000000000000000000000000000000000000000000000
printf 'PASS: %s choked hash exchange, authenticated leaf/piece proofs, short data, padding and correlated rejections\n' "$peer_transport"
