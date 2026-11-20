set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-v2-test.XXXXXXXX")
server=;client=;filter=
trap 'stop_children "$client" "$filter" "$server";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkdir "$work/temp"
TMPDIR=$work/temp;export TMPDIR
fixtures=$PWD/ref/libtorrent/v2-tests
v2_bad() {
    if bin/webtorrent info "$1" > "$work/json" 2> "$work/error";then printf 'Accepted invalid v2 metadata: %s\n' "$1";exit 1;fi
    [ ! -s "$work/json" ]
    [ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ]
}
v2_only() {
    od -An -v -tu1 "$1" | awk -f "$LIB_DIR/core/bencode.awk" -f test/v2-fixture.awk > "$2"
}
v2_only "$fixtures/v2_only.torrent" "$work/only.torrent"
cmp "$fixtures/v2_only.torrent" "$work/only.torrent"
bin/webtorrent info "$work/only.torrent" > "$work/json"
jq -e '.InfoHash=="95e04d0c4bad94ab206efa884666fd89777dbe4f7bd9945af1829037a85c6192" and .NumPieces==16 and .TotalLength==1048576 and .Files[0].Path==["test1MB"]' "$work/json" >/dev/null
bin/webtorrent info "$fixtures/v2_multipiece_file.torrent" > "$work/json"
jq -e '(.InfoHash|length)==40 and .NumPieces==16' "$work/json" >/dev/null
v2_only "$fixtures/v2_multipiece_file.torrent" "$work/hybrid-info.torrent"
bin/webtorrent info "$work/hybrid-info.torrent" > "$work/json"
jq -e '(.InfoHash|length)==64 and .NumPieces==16 and .TotalLength==1048576' "$work/json" >/dev/null
v2_only "$fixtures/v2_empty_file.torrent" "$work/empty-info.torrent"
bin/webtorrent info "$work/empty-info.torrent" > "$work/json"
jq -e '(.InfoHash|length)==64 and .NumFiles==3 and .Files[1].Length==0' "$work/json" >/dev/null
bin/webtorrent info "$fixtures/v2_multiple_files.torrent" > "$work/json"
jq -e '(.InfoHash|length)==64 and .NumFiles==3 and .NumPieces==3002 and .TotalLength==3145728600' "$work/json" >/dev/null
for name in no_piece_layers no_power2_piece invalid_file invalid_piece_layer invalid_piece_layer_root unknown_piece_layer_entry invalid_piece_layer_size non_multiple_piece_layer piece_layer_invalid_file_hash invalid_root_hash zero_root zero_root_small empty_filename;do
    v2_only "$fixtures/v2_$name.torrent" "$work/bad.torrent"
    v2_bad "$work/bad.torrent"
done
for name in overlong_integer unordered_files;do v2_bad "$fixtures/v2_$name.torrent";done
od -An -v -tu1 "$fixtures/v2_only.torrent" | awk -v action=corrupt -f "$LIB_DIR/core/bencode.awk" -f test/v2-fixture.awk > "$work/bad.torrent"
v2_bad "$work/bad.torrent"
grep 'piece layer root mismatch' "$work/error" >/dev/null
. ./test/torrent-v2-shapes.sh
for mode in download seed;do
    if bin/webtorrent "$mode" "$fixtures/v2_only.torrent" --out "$work/output" > "$work/out" 2> "$work/error";then exit 1;fi
    [ ! -s "$work/out" ] && [ ! -e "$work/output" ]
    grep 'v2 transfers are not implemented yet' "$work/error" >/dev/null
done
port=$((42000+$$%10000))
cp "$fixtures/v2_only.torrent" "$work/body"
dash test/webseed-server.sh "$port" "$work/body" & server=$!
sleep 1
bin/webtorrent info "http://127.0.0.1:$port/file.torrent" > "$work/json"
jq -e '.InfoHash=="95e04d0c4bad94ab206efa884666fd89777dbe4f7bd9945af1829037a85c6192"' "$work/json" >/dev/null
[ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ]
. ./test/torrent-v2-cancel.sh
printf 'PASS: v2-only info, SHA-256 identity, authenticated layers, aligned pieces, empty files, malformed metadata, URL and cleanup\n'
