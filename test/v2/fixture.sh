set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib"
. "$LIB_DIR/merkle/root.sh"
. "$V2_TEST_DIR/hash.sh"
dir="$V2_FIXTURE"
mkdir -p "$dir/data/root"
printf abcde > "$dir/data/root/a"
awk 'BEGIN{for(i=0;i<82043;i++)printf "%c",(i*37+11)%256}' > "$dir/data/root/b"
: > "$dir/data/root/c"
v2_hash 0 < "$dir/data/root/a" > "$dir/a-root"
v2_hash 3 < "$dir/data/root/b" > "$dir/b-root"
dd if="$dir/data/root/b" of="$dir/first" bs=65536 count=1 2>/dev/null
dd if="$dir/data/root/b" of="$dir/last" bs=65536 skip=1 2>/dev/null
v2_hash 2 < "$dir/first" > "$dir/layer"
v2_hash 2 < "$dir/last" >> "$dir/layer"
{
    printf 'd4:infod9:file treed4:rootd1:ad0:d6:lengthi5e11:pieces root32:'
    cat "$dir/a-root"
    printf 'ee1:bd0:d6:lengthi82043e11:pieces root32:'
    cat "$dir/b-root"
    printf 'ee1:cd0:d6:lengthi0eeeee12:meta versioni2e4:name8:advisory12:piece lengthi65536ee12:piece layersd32:'
    cat "$dir/b-root"
    printf '64:'
    cat "$dir/layer"
    printf 'ee'
} > "$dir/source.torrent"
bin/webtorrent info "$dir/source.torrent" > "$dir/info.json"
od -An -v -tu1 "$dir/source.torrent" | awk -v dir="$dir" -f lib/core/utf8.awk -f lib/core/bencode.awk -f lib/core/json.awk -f lib/metainfo/files.awk -f "$V2_TEST_DIR/plan.awk"
