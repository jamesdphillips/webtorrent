set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
mode=${1-good}; shell=${2-dash}
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-pipeline.XXXXXXXX")
tracker= server= client= watchdog=
cleanup() {
    for child in "$watchdog" "$client" "$server" "$tracker"; do
        [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
deadline() {
    trap - 0
    sleeper=
    trap '[ -z "$sleeper" ] || { kill "$sleeper" 2>/dev/null || :; wait "$sleeper" 2>/dev/null || :; }; exit' INT TERM HUP
    sleep 30 & sleeper=$!; wait "$sleeper" || return
    : > "$work/timed-out"
    printf 'FAIL: pipeline deadline expired\n' >&2
    kill "$client" 2>/dev/null || :
}
. ./test/listen-port.sh
mkdir "$work/temp"
awk 'BEGIN{for(i=0;i<300001;i++)printf "%c",i%256}' > "$work/payload"
{
    printf 'd5:filesld6:lengthi123456e4:pathl1:aeed6:lengthi176545e4:pathl1:beee4:name6:bundle12:piece lengthi262144e6:pieces40:'
    dd if="$work/payload" bs=262144 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=262144 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
dash test/pipeline-server.sh 0 "$work/payload" 262144 "$mode" "$work/windows" "$work/peer-port" 2> "$work/server.error" & server=$!
port=$(test_wait_port "$server" "$work/peer-port") || { cat "$work/server.error";exit 1; }
{
    printf 'd8:intervali60e5:peers6:'
    awk -v port="$port" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(port/256),port%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh 0 "$work/tracker" '200 OK' "$work/tracker-port" & tracker=$!
announce=$(test_wait_port "$tracker" "$work/tracker-port")
url=http://127.0.0.1:$announce/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file.torrent"
TMPDIR=$work/temp
export TMPDIR
if [ "$shell" = system ]; then
    bin/webtorrent "$work/file.torrent" --out "$work/destination" > "$work/out" 2> "$work/error" & client=$!
else
    dash bin/webtorrent "$work/file.torrent" --out "$work/destination" > "$work/out" 2> "$work/error" & client=$!
fi
deadline & watchdog=$!
status=0; wait "$client" || status=$?; client=
kill "$watchdog" 2>/dev/null || :; wait "$watchdog" 2>/dev/null || :; watchdog=
[ ! -e "$work/timed-out" ]
[ ! -s "$work/out" ]
case $mode in
    good|duplicate)
        [ "$status" -eq 0 ] || { cat "$work/error" "$work/server.error"; exit 1; }
        cat "$work/destination/bundle/a" "$work/destination/bundle/b" > "$work/result"
        cmp "$work/payload" "$work/result"
        [ "$(grep -c '^0 8$' "$work/windows")" -eq 2 ]
        grep '^1 3$' "$work/windows" >/dev/null ;;
    *) [ "$status" -ne 0 ] && [ ! -e "$work/destination" ]
       grep "^sent $mode$" "$work/windows" >/dev/null ;;
esac
grep '^0 8$' "$work/windows" >/dev/null
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
printf 'PASS: eight-request TCP pipeline, reversed replies, %s, %s shell\n' "$mode" "$shell"
