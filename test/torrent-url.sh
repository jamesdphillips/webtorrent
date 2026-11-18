set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-url.XXXXXXXX")
children= seeder=
cleanup() {
    for child in $children "$seeder"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
base=$((42000+$$%10000))
metadata=$((base+1)); redirect=$((base+2)); invalid=$((base+3)); port=$((base+4))
printf hi > "$work/payload"
url=http://127.0.0.1:$base/tiny
{
    printf 'd4:infod6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/payload"
    printf 'e8:url-list%s:%se' "${#url}" "$url"
} > "$work/file.torrent"
source=http://127.0.0.1:$metadata/file.torrent
status=$(printf '302 Found\r\nLocation: %s' "$source")
printf 'not a torrent' > "$work/invalid"
for entry in "$base:payload" "$metadata:file.torrent" "$invalid:invalid"; do
    dash test/webseed-server.sh "${entry%%:*}" "$work/${entry#*:}" & children="$children $!"
done
printf '' > "$work/redirect"
dash test/webseed-server.sh "$redirect" "$work/redirect" "$status" & children="$children $!"
sleep 1
mkdir "$work/temp"
TMPDIR=$work/temp
export TMPDIR
run() { dash bin/webtorrent "$@" > "$work/out" 2> "$work/error"; }
run info "$source"
jq -e '.Name == "tiny" and .TotalLength == 2' "$work/out" >/dev/null
run "http://127.0.0.1:$redirect/file.torrent" --stdout
cmp "$work/payload" "$work/out"
mkdir "$work/data"
cp "$work/payload" "$work/data/tiny"
dash bin/webtorrent seed "$source" --out "$work/data" --port "$port" > "$work/out" 2> "$work/error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/error" >/dev/null; do
    tries=$((tries+1)); [ "$tries" -lt 10 ] || { cat "$work/error"; exit 1; }; sleep 1
done
kill "$seeder"; wait "$seeder" || :; seeder=
if run info "http://127.0.0.1:$invalid/file.torrent"; then exit 1; fi
[ ! -s "$work/out" ] && [ -s "$work/error" ]
[ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]
printf 'PASS: torrent URLs, redirects, verified download, seeding, invalid data, cleanup\n'
