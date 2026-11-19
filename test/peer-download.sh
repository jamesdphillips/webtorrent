set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-test.XXXXXXXX")
children=
mode=${1-good}
scenario=$mode;barrier=;first_subset=first;last_subset=last;first_mode=$mode;last_mode=$mode
peer_server=test/peer-server.sh;last_host=127.0.0.1
case $scenario in
    concurrent|failover|cancel|exchange|private-exchange)
        mode=good;first_mode=good;last_mode=good;barrier=$work/gate;mkdir "$barrier"
        if [ "$scenario" = failover ];then first_subset=both;last_subset=both;last_mode=corrupt;fi ;;
esac
case $scenario in
    exchange|private-exchange) peer_server=test/pex-outgoing-server.sh;last_host=::1 ;;
esac
if [ "$scenario" = private-exchange ];then first_mode=private;last_mode=private;fi
if [ "$scenario" = cancel ];then first_mode=stall;last_mode=stall;fi
cleanup() {
    for child in $children; do kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000 + $$ % 10000))
first=$((port+1)); last=$((port+2))
awk 'BEGIN {for(i=0;i<40000;i++) printf "%c",i%256}' > "$work/payload"
{
    printf 'd5:filesld6:lengthi27000e4:pathl1:aeed6:lengthi13000e4:pathl1:beee4:name6:bundle12:piece lengthi20000e6:pieces40:'
    dd if="$work/payload" bs=20000 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=20000 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
if [ "$scenario" = private-exchange ];then
    dd if="$work/info" bs=1 count="$(($(wc -c < "$work/info")-1))" 2>/dev/null > "$work/private"
    printf '7:privatei1ee' >> "$work/private";mv "$work/private" "$work/info"
fi
announce=http://127.0.0.1:$port/announce
{
    printf 'd8:announce%s:%s4:info' "${#announce}" "$announce"
    cat "$work/info"
    printf e
} > "$work/file.torrent"
{
    if [ "$last_host" = ::1 ];then
        printf 'd8:intervali60e5:peersld2:ip9:127.0.0.14:porti%seed2:ip3:::14:porti%seeee' "$first" "$last"
    else
    printf 'd8:intervali60e5:peers12:'
    awk -v first="$first" -v last="$last" 'BEGIN {
        printf "%c%c%c%c%c%c",127,0,0,1,int(first/256),first%256
        printf "%c%c%c%c%c%c",127,0,0,1,int(last/256),last%256
    }'
    printf e
    fi
} > "$work/tracker"
dash test/webseed-server.sh "$port" "$work/tracker" & tracker_server=$!;children="$children $tracker_server"
# Each peer accepts one real client; probes would consume it.
dash "$peer_server" "$first" "$work/payload" 20000 "$first_subset" "$first_mode" "$barrier" "$last" 127.0.0.1 & first_server=$!;children="$children $first_server"
dash "$peer_server" "$last" "$work/payload" 20000 "$last_subset" "$last_mode" "$barrier" "$first" "$last_host" & last_server=$!;children="$children $last_server"
sleep 1
set --
[ -z "${PEER_TEST_OPTION-}" ] || set -- "$PEER_TEST_OPTION"
if [ "$scenario" = cancel ];then . ./test/peer-cancel.sh;exit;fi
if [ "$mode" != good ]; then
    if dash bin/webtorrent "$work/file.torrent" --out "$work/destination" "$@" > "$work/out" 2> "$work/error"; then exit 1; fi
    [ ! -s "$work/out" ] && [ ! -e "$work/destination" ]
    printf 'PASS: rejected peer %s without publishing data\n' "$mode"
    exit 0
fi
dash bin/webtorrent "$work/file.torrent" --out "$work/destination" "$@" > "$work/out" 2> "$work/error" || { cat "$work/error"; exit 1; }
[ ! -s "$work/out" ]
cat "$work/destination/bundle/a" "$work/destination/bundle/b" > "$work/result"
cmp "$work/payload" "$work/result"
case $scenario in
    exchange|private-exchange)
        wait "$first_server";wait "$last_server";children=$tracker_server ;;
esac
grep 'info_hash=%' "$work/tracker.log" >/dev/null
grep 'compact=1' "$work/tracker.log" >/dev/null
if [ -n "$barrier" ];then
    [ -s "$barrier/$first" ] && [ -s "$barrier/$last" ]
    if [ "$scenario" = failover ];then
        awk '{seen[$1]=1}END{if(!seen[0] || !seen[1])exit 1}' "$barrier/$first"
    fi
fi
printf 'PASS: tracker-only torrent, two partial %s peers, binary blocks, cross-file pieces\n' "${PEER_TEST_TRANSPORT-TCP}"
