set -eu
cd "$(dirname "$0")/.."
original=$PWD
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-library.XXXXXXXX")
server=
cleanup() {
    [ -z "$server" ] || { kill "$server" 2>/dev/null || :; wait "$server" 2>/dev/null || :; }
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
# A consumer gets libraries only, at a path containing spaces.
mkdir "$work/library bundle" "$work/temp"
cp -R lib "$work/library bundle/lib"
LIB_DIR=$work/library\ bundle/lib
. "$LIB_DIR/torrent/api.sh"
TMPDIR=$work/temp
export TMPDIR
port=$((42000+$$%10000))
printf hi > "$work/payload"
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/payload"
    printf e
} > "$work/info"
url=http://127.0.0.1:$port/payload
{ printf d4:info; cat "$work/info"; printf '8:url-list%s:%se' "${#url}" "$url"; } > "$work/file.torrent"
dash test/webseed-server.sh "$port" "$work/payload" & server=$!
sleep 1
source=outer_source; mode=outer_mode
trap > "$work/traps-before"
torrent_run info "$work/file.torrent" "$work" no "$work/state" 6881 no '' > "$work/info.json"
jq -e '.Name=="tiny" and .Files[0].Length==2' "$work/info.json" >/dev/null
torrent_run download "$work/file.torrent" "$work/output" no "$work/state" 6881 no '' > "$work/out"
[ ! -s "$work/out" ]; cmp "$work/payload" "$work/output/tiny"
. "$LIB_DIR/resume/store.sh"
resume_open "$work/state"
digest=$(openssl dgst -sha1 "$work/payload"); digest=${digest##* }
resume_save "$work/payload" "$digest" 2
kill "$server"; wait "$server" 2>/dev/null || :; server=
torrent_run download "$work/file.torrent" "$work" yes "$work/state" 6881 no '' yes > "$work/resumed"
cmp "$work/payload" "$work/resumed"
[ "$source:$mode" = outer_source:outer_mode ]
trap > "$work/traps-after"; cmp "$work/traps-before" "$work/traps-after"
if torrent_run wrong "$work/file.torrent" "$work" no "$work/state" 6881 no '' > "$work/out" 2> "$work/error"; then exit 1; fi
[ ! -s "$work/out" ]
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
# Module files must not reach back through the CLI to perform work.
find lib -type f \( -name '*.sh' -o -name '*.awk' \) -exec awk '/SRC_DIR|LIB_DIR\/\.\.\/(bin|src)\//{print FILENAME ":" FNR ":" $0}' {} + > "$work/backlinks"
if [ -s "$work/backlinks" ]; then
    cat "$work/backlinks" >&2; exit 1
fi
LIB_DIR=$original/lib
. "$LIB_DIR/native/build-datagram.sh"
build_datagram "$work/udp"
[ -x "$work/udp" ]
"$work/udp" > "$work/clock"
[ "$(wc -c < "$work/clock")" -eq 8 ]
. "$LIB_DIR/native/build-transport.sh"
ln -s "$original/../shcc-cli" "$work/shcc-cli"
LIB_DIR=$work/library\ bundle/lib
printf 'invalid translation unit\n' > "$LIB_DIR/native/dtls-client.c"
printf preserved > "$work/preserved"
if build_transport "$work/preserved" > "$work/out" 2> "$work/error"; then exit 1; fi
[ "$(cat "$work/preserved")" = preserved ] && [ ! -s "$work/out" ]
printf 'PASS: libraries without CLI files, isolated calls, spaced paths, native builder API\n'
