set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR="$V2_PROJECT/lib"
. "$LIB_DIR/merkle/piece.sh"
. "$LIB_DIR/peer/hashes.sh"
. "$LIB_DIR/merkle/proof.sh"
work=$(mktemp -d /tmp/webtorrent-v2-cache-proof.XXXXXXXX)
trap 'rm -rf "$work"' 0
seed_root=$work/seed
mkdir "$seed_root"
od -An -v -tu1 ref/libtorrent/v2-tests/v2_only.torrent | awk -v action=layers -v dir="$seed_root" -f lib/core/bencode.awk -f test/v2-fixture.awk > "$work/manifest"
read -r hash_root hash_base < "$work/manifest"
[ "$hash_root" = 515ea9181744b817744ded9d2e8e9dc6a8450c0b0c52e24b5077f302ffbd9008 ]
mv "$seed_root/$hash_root" "$seed_root/layer-$hash_root"
printf '%s\n' "$hash_base" > "$seed_root/v2"
printf '%s 0 1048576 6\n' "$hash_root" > "$seed_root/v2-files"
hash_valid=1;hash_proof=3
for hash_length in 2 4 8 16;do
    hash_index=0
    while [ "$hash_index" -lt 16 ];do
        hash_body
        v2_proof "$hash_base" "$hash_index" "$hash_length" "$hash_proof" 6 "$hash_root" < "$work/hash-body"
        hash_index=$((hash_index+hash_length))
    done
done
[ ! -e "$seed_root/payload" ]
hash_index=0;hash_length=16;hash_proof=0
hash_body
cmp "$seed_root/layer-$hash_root" "$work/hash-body"
v2_proof "$hash_base" 0 16 0 6 "$hash_root" < "$work/hash-body"
rm -rf "$work/tree-$hash_root"
printf x | dd of="$seed_root/layer-$hash_root" bs=1 count=1 conv=notrunc 2>/dev/null
if hash_body;then exit 1;fi
[ ! -d "$work/tree-$hash_root" ]
set -- "$work"/tree-*.????????
[ ! -e "$1" ]
printf 'PASS: published libtorrent root authenticates all 2/4/8/16-hash ranges; omitted proofs and corrupt-layer rejection\n'
