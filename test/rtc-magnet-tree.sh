. "$LIB_DIR/merkle/root.sh"
. "$LIB_DIR/merkle/data.sh"
mkdir "$base/data"
awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$base/data/tiny"
v2_hash 2 <"$base/data/tiny" >"$base/root"
for piece in 0 1;do
    dd if="$base/data/tiny" of="$base/piece" bs=32768 skip="$piece" count=1 2>/dev/null
    v2_hash 1 <"$base/piece" >>"$base/layer"
    openssl dgst -sha1 -binary "$base/piece" >>"$base/v1-hashes"
done
{
    printf 'd9:file treed4:tinyd0:d6:lengthi40000e11:pieces root32:'
    cat "$base/root";printf 'eee'
    [ "$rtc_format" != hybrid ] || printf '6:lengthi40000e'
    printf '12:meta versioni2e4:name4:tiny12:piece lengthi32768e'
    if [ "$rtc_format" = hybrid ];then printf '6:pieces40:';cat "$base/v1-hashes";fi
    printf '7:privatei1e9:zzpadding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf e
} >"$base/info"
{
    printf 'd4:info';cat "$base/info";printf '12:piece layersd32:'
    cat "$base/root";printf '64:';cat "$base/layer";printf ee
} >"$base/source.torrent"
. "$LIB_DIR/metainfo/read.sh"
. "$LIB_DIR/torrent/download.sh"
. "$LIB_DIR/torrent/seed.sh"
fail(){ printf '%s\n' "$*" >&2;exit 1; }
work=$seed_root;out=$base/data
od -An -v -tu1 "$base/source.torrent" >"$work/bytes"
metainfo_read "$work" yes yes >"$base/seed.json"
seed_snapshot
openssl dgst -sha256 -binary "$work/info" >"$work/info-full"
full=$(od -An -v -tx1 "$work/info-full" | tr -d ' \n')
topics=xt=urn:btmh:1220$full
if [ "$rtc_format" = hybrid ];then
    openssl dgst -sha1 -binary "$work/info" >"$work/info-sha"
    wire=$(od -An -v -tx1 "$work/info-sha" | tr -d ' \n')
    topics=xt=urn:btih:$wire\&$topics
else
    dd if="$work/info-full" of="$work/info-sha" bs=20 count=1 2>/dev/null
    expected_hash=$full
fi
