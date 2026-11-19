set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-resume-cli.XXXXXXXX")
peer= tracker=
cleanup() {
    for child in "$peer" "$tracker"; do
        [ -z "$child" ] || { kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; }
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000+$$%10000)); announce=$((port+1))
mkdir "$work/temp"
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' > "$work/payload"
{
    printf 'd6:lengthi40000e4:name4:tiny12:piece lengthi20000e6:pieces40:'
    dd if="$work/payload" bs=20000 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=20000 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
url=http://127.0.0.1:$announce/announce
{ printf 'd8:announce%s:%s4:info' "${#url}" "$url"; cat "$work/info"; printf e; } > "$work/file.torrent"
{
    printf 'd8:intervali60e5:peers6:'
    awk -v p="$port" 'BEGIN{printf "%c%c%c%c%c%c",127,0,0,1,int(p/256),p%256}'
    printf e
} > "$work/tracker"
dash test/webseed-server.sh "$announce" "$work/tracker" & tracker=$!
TMPDIR=$work/temp
export TMPDIR
run() {
    if [ "${1-${RESUME_SHELL-dash}}" = system ]; then
        bin/webtorrent "$work/file.torrent" --resume --state "$work/state" --out "$work/output" > "$work/out" 2> "$work/error"
    else
        dash bin/webtorrent "$work/file.torrent" --resume --state "$work/state" --out "$work/output" > "$work/out" 2> "$work/error"
    fi
}
dash test/peer-server.sh "$port" "$work/payload" 20000 first > "$work/peer.log" 2>&1 & peer=$!
sleep 1
if run; then exit 1; fi
[ ! -e "$work/output/tiny" ] && [ ! -s "$work/out" ]
[ "$(find "$work/state/pieces" -type f | wc -l)" -eq 1 ]
kill "$peer" 2>/dev/null || :; wait "$peer" 2>/dev/null || :; peer=
# The new peer only serves the missing piece; the first must survive the process.
dash test/peer-server.sh "$port" "$work/payload" 20000 last > "$work/peer.log" 2>&1 & peer=$!
sleep 1
run || { cat "$work/error" "$work/peer.log"; exit 1; }
cmp "$work/payload" "$work/output/tiny"
kill "$peer" 2>/dev/null || :; wait "$peer" 2>/dev/null || :; peer=
kill "$tracker"; wait "$tracker" 2>/dev/null || :; tracker=
rm -rf "$work/output"
run
cmp "$work/payload" "$work/output/tiny"
if grep 'contacting peer' "$work/error" >/dev/null; then exit 1; fi
# A damaged saved piece cannot become output, even when the cache was complete.
rm -rf "$work/output"
for file in "$work/state/pieces/"*; do printf X | dd of="$file" bs=1 seek=123 conv=notrunc 2>/dev/null; done
if run; then exit 1; fi
[ ! -e "$work/output/tiny" ] && [ ! -s "$work/out" ]
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
printf 'PASS: CLI TCP resume across runs, missing-only peer, offline cache, corruption rejection\n'
