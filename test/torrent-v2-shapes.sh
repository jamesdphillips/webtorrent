{
    printf 'd9:file treed3:dird'
    for letter in a b;do
        printf '1:%sd0:d6:lengthi1e11:pieces root32:' "$letter"
        printf '%s' "$letter" | openssl dgst -sha256 -binary
        printf ee
    done
    printf 'ee12:meta versioni2e4:name7:display12:piece lengthi16384ee'
} > "$work/info"
{ printf d4:info;cat "$work/info";printf '12:piece layersdee'; } > "$work/shapes.torrent"
expected=$(openssl dgst -sha256 "$work/info");expected=${expected##* }
bin/webtorrent info "$work/shapes.torrent" > "$work/json"
jq -e --arg hash "$expected" '.InfoHash==$hash and .Name=="display" and .NumFiles==2 and .TotalLength==2 and .NumPieces==2 and .Files[0].Path==["dir","a"] and .Files[1].Path==["dir","b"]' "$work/json" >/dev/null
printf 'd9:file treed5:emptyd0:d6:lengthi0eeee12:meta versioni2e4:name5:empty12:piece lengthi16384ee' > "$work/info"
{ printf d4:info;cat "$work/info";printf '12:piece layersdee'; } > "$work/shapes.torrent"
bin/webtorrent info "$work/shapes.torrent" > "$work/json"
jq -e '.NumFiles==1 and .NumPieces==0 and .TotalLength==0 and .Files[0].Path==["empty"]' "$work/json" >/dev/null
printf 'd4:infod12:meta versioni3eee' > "$work/bad.torrent"
v2_bad "$work/bad.torrent"
grep 'unsupported meta version' "$work/error" >/dev/null
printf 'd4:infod9:file treed0:d6:lengthi0eee12:meta versioni2e4:name1:x12:piece lengthi16384ee12:piece layersdee' > "$work/bad.torrent"
v2_bad "$work/bad.torrent"
grep 'invalid file tree leaf' "$work/error" >/dev/null
