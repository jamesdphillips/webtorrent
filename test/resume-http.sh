set -eu
export WEBTORRENT_DHT=no
resume_shell=${RESUME_HTTP_SHELL-dash}
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-resume-http.XXXXXXXX")
server= client=
stop() { [ -z "$server" ] || { kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; }; server=; }
trap 'stop; [ -z "$client" ] || { kill "$client" 2>/dev/null || :; wait "$client" 2>/dev/null || :; }; rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
port=$((42000+$$%10000))
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' > "$work/payload"
{
    printf 'd6:lengthi40000e4:name4:tiny12:piece lengthi20000e6:pieces40:'
    dd if="$work/payload" bs=20000 count=1 2>/dev/null | openssl dgst -sha1 -binary
    dd if="$work/payload" bs=20000 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
url=http://127.0.0.1:$port/file
{ printf d4:info; cat "$work/info"; printf '8:url-list%s:%se' "${#url}" "$url"; } > "$work/file.torrent"
start() { dash test/http-range-server.sh "$port" "${2-$work/payload}" "$1" "$work/log" > "$work/server.log" 2>&1 & server=$!; sleep 1; }
run() { "$resume_shell" bin/webtorrent "$work/file.torrent" --resume --state "$work/state" --out "$work/out" > "$work/stdout" 2> "$work/error"; }
for mode in range ignore corrupt-range; do
    rm -rf "$work/state" "$work/out"; : > "$work/log"
    start partial
    if run; then exit 1; fi
    stop
    raw=$(find "$work/state/http" -name '*.part')
    [ "$(wc -c < "$raw")" -eq 10000 ]
    [ ! -e "$work/out/tiny" ] && [ ! -s "$work/stdout" ]
    start "$mode"
    run || { cat "$work/error" "$work/server.log"; exit 1; }
    cmp "$work/payload" "$work/out/tiny"
    grep "^$mode 10000$" "$work/log" >/dev/null
    if [ "$mode" != range ]; then grep "^$mode 0$" "$work/log" >/dev/null; fi
    stop
done
# Full-size provisional data is still rechecked and refetched when corrupt.
rm -rf "$work/out"
raw=$(find "$work/state/http" -name '*.part')
printf X | dd of="$raw" bs=1 seek=123 conv=notrunc 2>/dev/null
start range
run; cmp "$work/payload" "$work/out/tiny"; stop
rm -rf "$work/state" "$work/out"
start corrupt
if run; then exit 1; fi
[ ! -e "$work/out/tiny" ] && [ ! -s "$work/stdout" ]
stop
# TERM stops curl before its provisional snapshot is retained.
rm -rf "$work/state" "$work/out"
start stall
"$resume_shell" bin/webtorrent "$work/file.torrent" --resume --state "$work/state" --out "$work/out" > "$work/stdout" 2> "$work/error" & client=$!
tries=0
while :; do
    pending=$(find "$work/state" -name '.incoming.*' 2>/dev/null || :)
    if [ -n "$pending" ] && [ "$(wc -c < "$pending")" -gt 0 ]; then break; fi
    tries=$((tries+1)); [ "$tries" -lt 100 ]; sleep .1
done
kill "$client"
tries=0
while kill -0 "$client" 2>/dev/null; do tries=$((tries+1)); [ "$tries" -lt 50 ]; sleep .1; done
wait "$client" 2>/dev/null || :; client=; stop
raw=$(find "$work/state/http" -name '*.part')
saved=$(wc -c < "$raw")
[ "$saved" -gt 0 ] && [ "$saved" -le 10000 ]
[ "$(find "$work/state" -name '.incoming.*' | wc -l)" -eq 0 ]
start range
run; cmp "$work/payload" "$work/out/tiny"; stop
. ./test/resume-http-multi.sh
printf 'PASS: HTTP partial resume, byte ranges, ignored ranges, changed bytes, full-cache rechecks\n'
