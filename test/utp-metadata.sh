set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-metadata.XXXXXXXX")
server=
cleanup() {
    stop_children "$server"
    if [ "${UTP_METADATA_KEEP_WORK-no}" = yes ];then printf 'uTP metadata test files: %s\n' "$work"
    else rm -rf "$work";fi
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
{
    printf 'd6:lengthi0e4:name4:tiny7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi16e6:pieces0:e'
} > "$work/info"
hash=$(openssl dgst -sha1 "$work/info");hash=${hash##* }
port=$((42000+$$%10000))
for transport in auto utp;do
    rm -rf "$work/peer" "$work/stream"
    dash test/utp-metadata-peer.sh "$work" "$port" > "$work/server.out" 2> "$work/server.error" & server=$!
    tries=0
    until [ -f "$work/stream/ready" ];do
        tries=$((tries+1));[ "$tries" -lt 100 ] && kill -0 "$server" 2>/dev/null || { cat "$work/server.error";exit 1; }
        sleep .1
    done
    "${UTP_METADATA_SHELL-dash}" bin/webtorrent info "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$port" --transport "$transport" \
        > "$work/result" 2> "$work/error" || { cat "$work/error" "$work/server.error";exit 1; }
    jq -e --arg hash "$hash" '.InfoHash==$hash and .Name=="tiny"' "$work/result" >/dev/null
    stop_children "$server";server=
    port=$((port+1))
done
printf 'PASS: CLI auto/forced uTP magnet lookup, multi-block binary metadata and verified hash\n'
