set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
root=$PWD
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-download-test.XXXXXXXX")
good= bad=
cleanup() {
    for child in "$good" "$bad"; do
        [ -n "$child" ] || continue
        kill "$child" 2>/dev/null || :
        wait "$child" 2>/dev/null || :
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
port=$((42000 + $$ % 10000))
port_bad=$((port+1))
printf hi > "$work/good"
printf xx > "$work/bad"
dash test/webseed-server.sh "$port" "$work/good" & good=$!
dash test/webseed-server.sh "$port_bad" "$work/bad" & bad=$!
for listener in "$port" "$port_bad"; do
    tries=0
    until nc -z 127.0.0.1 "$listener"; do
        tries=$((tries+1)); [ "$tries" -lt 10 ] || exit 1
        sleep 1
    done
done
seed=http://127.0.0.1:$port/
bad_seed=http://127.0.0.1:$port_bad/
run() { dash bin/webtorrent "$@" > "$work/out" 2> "$work/error"; }
wrap() {
    { printf d4:info; cat "$work/info"
      printf '8:url-listl%s:%s%s:%see' "${#bad_seed}" "$bad_seed" "${#seed}" "$seed"
    } > "$work/file.torrent"
}
# A piece crosses two files; percent escaping is needed for the first path.
{
    printf 'd5:filesld6:lengthi2e4:pathl3:a beed6:lengthi2e4:pathl1:zeee4:name6:bundle12:piece lengthi3e6:pieces40:'
    printf hih | openssl dgst -sha1 -binary
    printf i | openssl dgst -sha1 -binary
    printf e
} > "$work/info"
wrap
run "$work/file.torrent" --out "$work/destination"
[ ! -s "$work/out" ]
cmp "$work/good" "$work/destination/bundle/a b"
cmp "$work/good" "$work/destination/bundle/z"
grep 'GET /bundle/a%20b ' "$work/good.log" >/dev/null
grep 'seed failed' "$work/error" >/dev/null
run download "$work/file.torrent" --stdout
cmp "$work/good" "$work/out"
# Existing data must remain untouched.
if run "$work/file.torrent" --out "$work/destination"; then exit 1; fi
cmp "$work/good" "$work/destination/bundle/z"
# Every seed is corrupt: fail with no payload or published directory.
seed=$bad_seed
wrap
if run "$work/file.torrent" --stdout; then exit 1; fi
[ ! -s "$work/out" ]
# Malicious names are rejected before creating output files.
printf 'd6:lengthi0e4:name2:..12:piece lengthi3e6:pieces0:e' > "$work/info"
wrap
if run "$work/file.torrent" --out "$work/unsafe"; then exit 1; fi
[ ! -e "$work/unsafe" ]
# A single file's explicit URL does not get a name suffix.
seed=http://127.0.0.1:$port/payload
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi3e6:pieces20:'
    openssl dgst -sha1 -binary "$work/good"
    printf e
} > "$work/info"
wrap
run "$work/file.torrent" --out "$work/single"
cmp "$work/good" "$work/single/tiny"
grep 'GET /payload ' "$work/good.log" >/dev/null
mkdir "$work/default"
(cd "$work/default" && dash "$root/bin/webtorrent" "$work/file.torrent" > "$work/out" 2> "$work/error")
cmp "$work/good" "$work/default/tiny"
printf 'PASS: webseed download, cross-file pieces, corrupt mirror, stdout, safe paths\n'
