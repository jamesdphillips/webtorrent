set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib"
. "$LIB_DIR/merkle/root.sh"
. "$V2_TEST_DIR/hash.sh"
work=$(mktemp -d /tmp/webtorrent-v2-plan-check.XXXXXXXX)
trap 'rm -rf "$work"' 0
printf abc | v2_hash 0 > "$work/abc"
[ "$(od -An -v -tx1 "$work/abc" | tr -d ' \n')" = ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad ]
awk 'BEGIN{for(i=0;i<82043;i++)printf "%c",(i*37+11)%256}' > "$work/data"
dd if="$work/data" of="$work/first" bs=65536 count=1 2>/dev/null
dd if="$work/data" of="$work/last" bs=65536 skip=1 2>/dev/null
v2_hash 2 < "$work/first" > "$work/pieces"
v2_hash 2 < "$work/last" >> "$work/pieces"
openssl dgst -sha256 -binary "$work/pieces" > "$work/expected"
v2_hash 3 < "$work/data" > "$work/actual"
cmp "$work/expected" "$work/actual"
(dd if="$work/data" bs=8192 count=1 2>/dev/null;sleep .1;dd if="$work/data" bs=8192 skip=1 2>/dev/null) | v2_hash 3 > "$work/fragmented"
cmp "$work/expected" "$work/fragmented"
awk 'NR==1{if($1!=0||$2!=0)exit 1} {if($1!=NR-1||$2!=next_offset||$3<1||length($5)!=64)exit 1;next_offset+=$3} END{if(NR!=3002||next_offset!=3145728600)exit 1}' "$V2_LARGE_PLAN"
printf 'PASS: v2 piece map has contiguous storage and file-aligned wire indexes; short pieces hash to the selected layer\n'
