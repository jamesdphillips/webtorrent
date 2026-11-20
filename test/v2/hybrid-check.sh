set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
proto=${V2_TEST_PROJECT-$V2_PROJECT}
LIB_DIR=$proto/lib;export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d /tmp/webtorrent-v2-hybrid.XXXXXXXX)
server=
trap 'stop_children "$server";v2_work_close' 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
port=$((43000+$$%9000))
printf hi > "$work/data"
for kind in hybrid legacy missing-tree future;do
    root=$work/$kind;seed=$root/seed
    mkdir -p "$seed/peers"
    ln -s "$work/udp" "$root/udp"
    if [ "$kind" = hybrid ];then
        od -An -v -tu1 ref/libtorrent/v2-tests/v2_multipiece_file.torrent | awk -f "$LIB_DIR/core/bencode.awk" -f "$V2_TEST_DIR/info-span.awk" > "$seed/info"
    else
        {
            printf 'd6:lengthi2e'
            case $kind in missing-tree) printf '12:meta versioni2e' ;; future) printf '12:meta versioni3e' ;; esac
            printf '4:name4:tiny12:piece lengthi16384e6:pieces20:'
            openssl dgst -sha1 -binary "$work/data"
            printf e
        } > "$seed/info"
    fi
    openssl dgst -sha1 -binary "$seed/info" > "$seed/info-sha"
    openssl rand 20 > "$seed/peer-id"
    hash1=$(od -An -v -tx1 "$seed/info-sha" | tr -d ' \n')
    hash2=$(openssl dgst -sha256 "$seed/info");hash2=${hash2##* }
    "$work/udp" listen "$port" /bin/sh "$V2_TEST_DIR/metadata-listen.sh" "$root" > "$root/server.out" 2> "$root/server.error" & server=$!
    tries=0
    until [ -f "$root/listening" ];do tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .1;done
    uri=magnet:?xt=urn:btih:$hash1\&xt=urn:btmh:1220$hash2\&x.pe=127.0.0.1:$port
    if [ "$kind" = hybrid ];then
        dash "$proto/bin/webtorrent" info "$uri" --no-dht --transport tcp --state "$root/state" > "$root/json" 2> "$root/error" || { cat "$root/error" "$root/server.error";exit 1; }
        jq -e --arg hash "$hash1" '.InfoHash==$hash and .NumPieces==16' "$root/json" >/dev/null
        [ ! -s "$seed/hash-log" ]
        case $hash2 in *0) bad=${hash2%?}1 ;; *) bad=${hash2%?}0 ;; esac
        if dash "$proto/bin/webtorrent" info "magnet:?xt=urn:btih:$hash1&xt=urn:btmh:1220$bad&x.pe=127.0.0.1:$port" --no-dht --transport tcp --state "$root/bad-state" > "$root/bad.json" 2> "$root/bad.error";then exit 1;fi
        [ ! -s "$root/bad.json" ]
    else
        if dash "$proto/bin/webtorrent" info "$uri" --no-dht --transport tcp --state "$root/state" > "$root/json" 2> "$root/error";then
            printf 'FAIL: dual-topic magnet accepted %s metadata\n' "$kind" >&2;exit 1
        fi
        [ ! -s "$root/json" ]
    fi
    stop_children "$server";server=
    port=$((port+1))
done
printf 'PASS: dual-topic hybrid fallback checks both digests and v2 shape without fetching unused layers; legacy, missing-tree and future metadata fail\n'
