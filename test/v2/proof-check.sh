set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib"
. "$LIB_DIR/merkle/root.sh"
. "$LIB_DIR/merkle/proof.sh"
work=$(mktemp -d /tmp/webtorrent-v2-proof-test.XXXXXXXX)
trap 'rm -rf "$work"' 0
mkdir "$work/layers"
od -An -v -tu1 ref/libtorrent/v2-tests/v2_only.torrent | awk -v action=layers -v dir="$work/layers" -f lib/core/bencode.awk -f test/v2-fixture.awk > "$work/manifest"
read -r expected base < "$work/manifest"
cp "$work/layers/$expected" "$work/0"
level=0;count=16
while [ "$count" -gt 1 ];do
    next=$((level+1));pair=0
    : > "$work/$next"
    while [ "$pair" -lt "$((count/2))" ];do
        dd if="$work/$level" of="$work/pair" bs=64 skip="$pair" count=1 2>/dev/null
        openssl dgst -sha256 -binary "$work/pair" >> "$work/$next"
        pair=$((pair+1))
    done
    count=$((count/2));level=$next
done
[ "$(od -An -v -tx1 "$work/4" | tr -d ' \n')" = "$expected" ]
v2_proof "$base" 0 16 3 6 "$expected" < "$work/0"
if v2_proof "$base" 16 16 3 6 "$expected" < "$work/0";then exit 1;fi
start=0
while [ "$start" -lt 16 ];do
    dd if="$work/0" of="$work/proof" bs=32 skip="$start" count=2 2>/dev/null
    index=$((start/2));level=1
    while [ "$level" -le 3 ];do
        if [ "$((index%2))" -eq 0 ];then uncle=$((index+1));else uncle=$((index-1));fi
        dd if="$work/$level" bs=32 skip="$uncle" count=1 2>/dev/null >> "$work/proof"
        index=$((index/2));level=$((level+1))
    done
    v2_proof "$base" "$start" 2 3 6 "$expected" < "$work/proof"
    dd if="$work/proof" of="$work/short" bs=1 count=159 2>/dev/null
    if v2_proof "$base" "$start" 2 3 6 "$expected" < "$work/short";then exit 1;fi
    printf x | dd of="$work/proof" bs=1 seek=0 conv=notrunc 2>/dev/null
    if v2_proof "$base" "$start" 2 3 6 "$expected" < "$work/proof";then exit 1;fi
    start=$((start+2))
done
printf 'PASS: BEP 52 whole-layer and all left/right partial proofs reach the pinned root; missing or corrupt hashes fail\n'
