set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
root=$PWD
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-info-test.XXXXXXXX")
trap 'rm -rf "$work"' 0
mkdir "$work/temp"
run() {
    TMPDIR="$work/temp" WEBTORRENT_ENGINE=/does/not/exist \
        dash "$root/bin/webtorrent" "$@" >"$work/out" 2>"$work/error"
}
cleaned() { [ "$(find "$work/temp" -type d | wc -l)" -eq 1 ]; }
reject() {
    if run info "$work/bad.torrent"; then exit 1; fi
    [ ! -s "$work/out" ] && [ -s "$work/error" ]
    cleaned
}
wrap() { { printf d4:info; cat "$work/info"; printf e; } > "$work/file with spaces.torrent"; }
pieces() { printf '\000\377123456789012345678'; }
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    pieces
    printf e
} > "$work/info"
wrap
expected=$(openssl dgst -sha1 "$work/info"); expected=${expected##* }
run info "$work/file with spaces.torrent"
[ ! -s "$work/error" ]; cleaned
jq -e --arg hash "$expected" '
    .Name == "tiny" and .InfoHash == $hash and .TotalLength == 2 and
    .NumFiles == 1 and .NumPieces == 1 and .PieceLength == 16 and
    .Files == [{Length:2,Path:["tiny"]}]
' "$work/out" > /dev/null

# Paths contain quotes, backslashes, a newline, and a UTF-8 character.
{
    printf 'd5:filesld6:lengthi2e4:pathl3:dir5:a"b\\\ne'
    printf 'ed6:lengthi0e4:pathl2:\303\251eee4:name6:bundle12:piece lengthi16e6:pieces20:'
    pieces
    printf e
} > "$work/info"
wrap
run info -- "$work/file with spaces.torrent"
jq -e '.Name == "bundle" and .NumFiles == 2 and .TotalLength == 2 and
    .Files[0].Path == ["dir","a\"b\\\n"] and .Files[1].Path == ["é"]' "$work/out" >/dev/null
cleaned
# Reading a relative filename must also work outside the repository.
(cd "$work" && run info 'file with spaces.torrent')

# Empty files, tracker tiers, webseeds, and DHT nodes remain useful metadata.
printf 'd6:lengthi0e4:name1:x12:piece lengthi16e6:pieces0:e' > "$work/info"
{
    printf 'd8:announce1:t13:announce-listll1:tee4:info'
    cat "$work/info"
    printf '5:nodesll1:hi80eee8:url-listl1:wee'
} > "$work/file with spaces.torrent"
run info "$work/file with spaces.torrent"
jq -e '.NumPieces == 0 and .TotalLength == 0 and .Announce == "t" and
    .AnnounceList == [["t"]] and .UrlList == ["w"] and .Nodes == [["h",80]]' "$work/out" >/dev/null
cleaned

for bad in '' de 'd4:infodee' 'd4:infoi-0ee' 'd4:infoi03ee' \
    'd04:infodee' 'd4:infode4:infodee' 'd1:bi1e1:ai2ee' 'd4:info999:x'; do
    printf '%s' "$bad" > "$work/bad.torrent"
    reject
done
cp "$work/file with spaces.torrent" "$work/bad.torrent"
printf e >> "$work/bad.torrent"
reject
{
    printf 'd4:infod6:lengthi0e4:name1:\37712:piece lengthi16e6:pieces0:ee'
} > "$work/bad.torrent"
reject
printf 'd4:infod6:lengthi0e4:name1:x12:piece lengthi16e6:pieces20:12345678901234567890ee' > "$work/bad.torrent"
reject
printf 'd4:infod6:lengthi9007199254740992e4:name1:x12:piece lengthi16e6:pieces0:ee' > "$work/bad.torrent"
reject
awk 'BEGIN { for (i=0;i<66;i++) printf "l"; for (i=0;i<66;i++) printf "e" }' > "$work/bad.torrent"
reject
if run info "$work/missing"; then exit 1; fi
if run info "$work/file with spaces.torrent" --stdout; then exit 1; fi
if run info; then exit 1; fi
printf 'PASS: local torrent JSON, binary info hash, UTF-8 paths, invalid data, cleanup\n'
